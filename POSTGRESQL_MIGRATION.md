# PostgreSQL migration from PGO to CloudNativePG

This runbook migrates a live Crunchy PGO PostgreSQL 17 installation to
CloudNativePG. CNPG cannot read pgBackRest repositories or reuse a PostgreSQL
17 data directory, so the migration is logical and requires a maintenance
window.

## Target layout

| Workload | CNPG cluster | PostgreSQL | Extensions |
| --- | --- | --- | --- |
| All applications except Tracearr | `postgresql` | 19.0 | pgvector, VectorChord |
| Tracearr | `postgresql-timescaledb` | 18.7 | TimescaleDB Community Edition |

TimescaleDB 2.32.2 supports PostgreSQL 16 through 18 only. Tracearr requires
TimescaleDB, so it stays on 18.7 until a PostgreSQL 19-compatible release
exists. The main cluster uses `postgresql-primary`; Tracearr uses
`postgresql-timescaledb-primary`.

Image Volume Extensions require Kubernetes 1.35 or later. The repository pins
k3s 1.37. When `highAvailability` is true, both clusters use quorum-based
synchronous replication with `dataDurability: preferred`.

## Prerequisites

- CloudNativePG 1.31.0-rc2 and the Barman Cloud plugin installed in
  `platform`. `roles/kubernetes_apps` applies the 1.31 CRDs before the chart.
- An S3-compatible bucket and an `Opaque` secret named
  `postgresql-backup-credentials` in the application namespace with
  `ACCESS_KEY_ID` and `ACCESS_SECRET_KEY`.
- `applications.postgresql.remoteBackupLocation` set to the bucket, endpoint,
  and region.
- `kubectl`, `psql`, `pg_dump`, and `pg_restore` available on the machine
  running the migration.
- A tested restore of at least one `pg_dump` archive.

## 1. Pre-flight

Record the PGO cluster, databases, users, extensions, and sizes:

```sh
NS=<application-namespace>
POD=$(kubectl get pods -n "$NS" \
  -l postgres-operator.crunchydata.com/cluster=postgresql,postgres-operator.crunchydata.com/role=master \
  -o jsonpath='{.items[0].metadata.name}')

kubectl exec -n "$NS" "$POD" -- psql -U postgres -c '\l'
kubectl exec -n "$NS" "$POD" -- psql -U postgres -Atc \
  "select datname from pg_database where not datistemplate order by 1"
kubectl exec -n "$NS" "$POD" -- psql -U postgres -c '\du'
```

For every application database, record extensions:

```sh
kubectl exec -n "$NS" "$POD" -- psql -U postgres -d <database> -c '\dx'
```

The expected application databases are listed in `charts/services/templates`.
`postgresql` and `template1` are not application databases; `postgres` is the
superuser database.

Take a fresh PGO backup and confirm it completed. Do not delete PGO PVCs or
backups until the migration is validated.

## 2. Freeze writes

Scale application workloads to zero, or disable their Helm releases, so no
application writes during the dump. Redis can stay up.

Confirm no application is connected:

```sh
kubectl exec -n "$NS" "$POD" -- psql -U postgres -Atc \
  "select datname, count(*) from pg_stat_activity where datname is not null group by 1"
```

## 3. Dump every database

Dump each database in custom format. Use `--no-owner` and `--no-acl`; CNPG
creates the roles and database owners declaratively.

```sh
mkdir -p pgo-dumps

for db in $(kubectl exec -n "$NS" "$POD" -- psql -U postgres -Atc \
  "select datname from pg_database where not datistemplate and datname <> 'postgres' order by 1"); do
  kubectl exec -n "$NS" "$POD" -- \
    pg_dump -U postgres -Fc --no-owner --no-acl -d "$db" > "pgo-dumps/$db.dump"
done
```

Validate the archives before proceeding:

```sh
for f in pgo-dumps/*.dump; do pg_restore -l "$f" >/dev/null || exit 1; done
```

## 4. Remove PGO

Remove the PGO Helm release and the old `PostgresCluster` resources. This
releases the `postgresql-primary` Service name used by the applications.

```sh
kubectl get postgrescluster -n "$NS"
kubectl delete postgrescluster -n "$NS" --all
kubectl get svc -n "$NS" postgresql-primary
```

The last command must return `NotFound` before continuing.

Delete the old PGO user Secrets so CloudNativePG can create them with the same
names:

```sh
kubectl get secret -n "$NS" -o name | grep 'postgresql-pguser-' | \
  xargs -r kubectl delete -n "$NS"
```

Keep the PGO pgBackRest repository, the dumps, and any PVCs your PGO
configuration retains until the migration is validated.

## 5. Deploy CloudNativePG

Deploy the repository's platform configuration. It uses the CloudNativePG
1.31.0-rc2 operator and CRDs; the chart runs with `crds.create: false` because
the 1.31 Helm chart is not released yet. It creates:

- the `postgresql` PostgreSQL 19 cluster and `postgresql-primary` alias;
- the `postgresql-timescaledb` PostgreSQL 18.7 cluster and
  `postgresql-timescaledb-primary` alias;
- certificates, ImageCatalog, ObjectStores, ScheduledBackups, and monitoring.

Wait for both clusters:

```sh
kubectl get cluster -n "$NS"
kubectl get pods -n "$NS" -l cnpg.io/cluster
```

Both clusters must report `Cluster in healthy state` before restoring.

## 6. Create application databases and roles

Enable the applications. Their `postgresql-<user>` Helm releases create the
`DatabaseRole` and `Database` for each application; CloudNativePG generates the
`postgresql-pguser-<user>` connection Secret. The applications may be unhealthy
until the data is restored; that is expected.

Wait for the database objects:

```sh
kubectl get databaserole,database -n "$NS"
kubectl get secret -n "$NS" | grep postgresql-pguser-
```

The `Database` resources must report `status.applied: true`.

## 7. Restore data

Restore as the application user so table ownership is correct. Fetch the
generated password from the connection Secret, then restore into the CNPG
primary pod:

```sh
PGPASSWORD=$(kubectl get secret -n "$NS" postgresql-pguser-<user> \
  -o jsonpath='{.data.password}' | base64 -d)

CNPG_POD=$(kubectl get pods -n "$NS" \
  -l cnpg.io/cluster=postgresql,cnpg.io/instanceRole=primary \
  -o jsonpath='{.items[0].metadata.name}')

kubectl exec -i -n "$NS" "$CNPG_POD" -- \
  env PGPASSWORD="$PGPASSWORD" \
  pg_restore -U <user> -d <database> --no-owner --no-acl < "pgo-dumps/<database>.dump"
```

Repeat for every database. For Tracearr, use the
`postgresql-timescaledb` primary pod and the `postgresql-pguser-tracearr`
Secret. The database already has the TimescaleDB extension; the dump's
`CREATE EXTENSION IF NOT EXISTS` is harmless.

After restoring, run `ANALYZE` on each database:

```sh
kubectl exec -n "$NS" "$CNPG_POD" -- \
  env PGPASSWORD="$PGPASSWORD" psql -U <user> -d <database> -c 'ANALYZE'
```

## 8. Validate

- Both CNPG clusters are healthy and have the expected number of instances.
- Every application database exists with the expected owner.
- `\dx` shows the expected extensions, including `timescaledb` in Tracearr.
- Spot-check row counts and application logins.
- Applications connect with `sslmode=verify-full` and do not report
  certificate errors.
- Run the application smoke tests for Immich, Odoo, Tracearr, and the Arr
  stack.

## 9. Take a fresh CNPG backup

Trigger a backup on both clusters and confirm it completed:

```sh
kubectl get backup -n "$NS"
kubectl get scheduledbackup -n "$NS"
```

Test a restore of one CNPG backup before declaring the migration complete.

## Rollback

Before the first write on CNPG, roll back by reinstalling the PGO release and
restoring from the PGO backup or the dumps. The PGO pgBackRest repository and
dumps remain the authoritative rollback source; keep PVCs if your PGO
configuration retains them.

After writes begin on CNPG, dump the affected CNPG databases and restore them
into PGO, or fix forward. Do not delete the PGO pgBackRest repository or dumps
until at least one validated CNPG backup exists.

## Cleanup

After validation and a successful restore test:

1. Delete the PGO PVCs and pgBackRest repository.
2. Remove the PGO CRDs and operator if they are still installed.
3. Remove the `pgo-dumps` directory from the migration host.
4. Update the inventory and remove any PGO-specific configuration.
