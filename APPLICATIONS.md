# Application catalog

All applications are enabled by default. Disable optional applications in [charts/services/values.yaml](charts/services/values.yaml); core cluster services remain enabled.

This page is the operational reference. It lists the included applications and only expands the ones that need credentials, external accounts, first-run configuration, or a non-default recovery procedure.

## Included services

| Area | Services |
| --- | --- |
| Core platform | Traefik, cert-manager, Descheduler, ddclient, External Secrets, Reflector, Reloader, Node Feature Discovery, Local Path Provisioner |
| Identity and delivery | Authentik, CrowdSec, Argo CD |
| Media | Jellyfin, Jellyseerr, Sonarr, Radarr, Lidarr, Bazarr, Prowlarr, Tdarr, Tracearr, Chaptarr, Transmission, Unpackerr, JOAL, FlareSolverr, Gluetun |
| Storage and home | Immich, Nextcloud, Filebrowser, MinIO, ArchiveBox, Home Assistant, n8n, Mosquitto |
| Monitoring and notifications | Gotify, Miniflux, Speedtest Tracker, Epic Games Free Games, Wakapi |
| Operations | NetBox, Homebox, Odoo, PostgreSQL, pgAdmin4, Redis, Redis Insight, Headlamp, Homer Operator |
| Hardware and gaming | OctoPrint, Obico, RED Discord Bot, Minecraft Bedrock, Akri, Intel GPU, NVIDIA GPU, AMD GPU |
| Backups and observability | Velero, Prometheus, Grafana, Blackbox Exporter, Loki, Tempo, Alloy, Node Problem Detector, S.M.A.R.T. Exporter, iDRAC Exporter, IPMI Exporter |
| AI and email | llama.cpp, Open WebUI, Stalwart |

## High availability

Redis, PostgreSQL, Authentik, CrowdSec, and Homer Operator run with three replicas by default. PostgreSQL clusters also use quorum-based synchronous replication with `dataDurability: preferred`. On limited hardware, set `highAvailability: false` in your inventory values to run one replica of each instead. This reduces resource use and fault tolerance.

```yaml
# In your inventory chartValuesOverrides or values.yaml
highAvailability: false  # Set to false to use 1 replica instead of 3
```

## Services that need manual setup

### Core platform and identity

- **Traefik:** Configure the [admin secret](charts/services/templates/traefik.yaml), then open `https://traefik.<your-domain>`.
- **cert-manager:** Configure the [Cloudflare secret](charts/services/templates/cert-manager.yaml) with the DNS-01 API token.
- **Authentik:** Open `https://auth.<your-domain>/if/flow/initial-setup/` for initial setup. Keep the trailing `/`.
- **CrowdSec:** Sign in to the [CrowdSec dashboard](https://app.crowdsec.net/sign-in), copy the enrollment key from [Security Engines](https://app.crowdsec.net/security-engines), then configure the [CrowdSec secret](charts/services/templates/crowdsec.yaml) with `enroll_key` and a random `bouncer_key`.
- **Argo CD:** Open `https://argo.<your-domain>` for initial setup.

### Media

- **Jellyfin, Jellyseerr, Bazarr, Prowlarr, Radarr, Lidarr, Sonarr, Tdarr, Tracearr, and Chaptarr:** Open the relevant `https://<service>.<your-domain>` address for its first-run configuration.
- **Arr stack:** Configure the [Arr secret](charts/services/templates/arr.yaml) with API keys. Add Tdarr's API key to the same secret.
- **Transmission:** Configure the [Transmission secret](charts/services/templates/transmission.yaml) with credentials.
- **JOAL:** Configure the [JOAL secret](charts/services/templates/joal.yaml) with an access token.
- **Gluetun:** Create an account with a [supported VPN provider](https://github.com/qdm12/gluetun-wiki/tree/main/setup/providers), then configure the [Gluetun secret](charts/services/templates/gluetun.yaml).

### Storage, home, and automation

- **Immich, Nextcloud, ArchiveBox, Home Assistant, and n8n:** Open the service URL for initial setup or account creation.
- **Filebrowser:** Sign in with `admin` / `admin`, then change the password.
- **MinIO:** Configure the [MinIO secret](charts/services/templates/minio.yaml) with access credentials.
- **Gotify:** Sign in with `admin` / `admin`, then change the password.
- **Miniflux:** Configure the [Miniflux secret](charts/services/templates/miniflux.yaml) with admin credentials.
- **Speedtest Tracker:** Generate an app key with `echo -n 'base64:'; openssl rand -base64 32;`, then configure the [secret](charts/services/templates/speedtest-tracker.yaml).
- **Epic Games Free Games:** Create a Gotify application, then configure the [secret](charts/services/templates/epicgames-freegames.yaml).
- **Wakapi:** Configure the [Wakapi secret](charts/services/templates/wakapi.yaml) with a password salt.

### Operations, hardware, and AI

- **NetBox and Odoo:** Change the default `admin` / `admin` credentials after first sign-in.
- **PostgreSQL:** Create an S3-compatible backup bucket and access key, then create a `postgresql-backup-credentials` Secret with `ACCESS_KEY_ID` and `ACCESS_SECRET_KEY`. The region is read from `applications.postgresql.remoteBackupLocation`.
- **pgAdmin4:** Configure the [pgAdmin4 secret](charts/services/templates/pgadmin4.yaml) with an admin password.
- **OctoPrint:** Create an account on first visit.
- **Obico:** Configure the [Obico secret](charts/services/templates/obico.yaml) with a Django secret key.
- **RED Discord Bot:** [Create a bot account](https://docs.discord.red/en/stable/bot_application_guide.html), then configure the [RED secret](charts/services/templates/red.yaml) with its token.
- **Minecraft Bedrock:** Connect on UDP port 30778.
- **Headlamp:** Enable `backup_keys_to_controller` to save its token to
  `keys_backup/<inventory-name>/headlamp-token` in the repository root on the
  Ansible controller. The inventory name is derived from the inventory file
  basename with a trailing `.yml` or `.yaml` removed.
- **Velero:** Create an S3-compatible backup bucket and access key, then configure the [Velero secrets](charts/services/templates/velero.yaml) with those credentials and an encryption key.
- **Prometheus and Grafana:** Configure the [Prometheus secret](charts/services/templates/prometheus.yaml) with Grafana admin credentials.
- **Loki and Tempo:** Configure their [Loki](charts/services/templates/loki.yaml) and [Tempo](charts/services/templates/tempo.yaml) secrets with MinIO credentials.
- **iDRAC Exporter and IPMI Exporter:** Configure the [iDRAC](charts/services/templates/idrac-exporter.yaml) and [IPMI](charts/services/templates/ipmi-exporter.yaml) secrets with credentials and target hosts.
- **llama.cpp:** Configure the [Hugging Face secret](charts/services/templates/llama.cpp.yaml) with an access token for faster model downloads.
- **Open WebUI:** Requires PostgreSQL. It connects to llama.cpp automatically when enabled; create an account at `https://chat.<your-domain>`.

### Email

- **Stalwart:** Configure the [Stalwart secret](charts/services/templates/stalwart.yaml) with S3 credentials and an admin password, then open `https://mail.<your-domain>`.
- **AWS relay:** Install [aws-smtp-relay](https://github.com/arch-anes/aws-smtp-relay) in your AWS account to relay email to and from Stalwart.
- **Cloudflare:** Do not proxy the `mail.example.org` CNAME through Cloudflare, because its proxy blocks mail traffic. See the [Cloudflare discussion](https://community.cloudflare.com/t/emails-blocked-since-cloudflare-firewall-applied/659995).
- **DNS records:** Open `https://mail.<your-domain>/manage/dns/<your-domain>/view` to download a zone file. Skip the `mail` MX and TXT records and TLSA records; add a `mail-ses` MX record for `inbound-smtp.<aws-region>.amazonaws.com` and `mail-ses` TXT records with `v=spf1 include:amazonses.com ~all`. See the [AWS SES](https://docs.aws.amazon.com/ses/latest/dg/eb-ingress.html) and [Stalwart](https://stalw.art/docs/install/dns) references.

## Backup and disaster recovery

### PostgreSQL version and extensions

The main PostgreSQL cluster runs the official CloudNativePG PostgreSQL 19.0
minimal image with pgvector and VectorChord Image Volume Extensions. Tracearr runs
on a dedicated PostgreSQL 18.7 cluster with the TimescaleDB Community Edition
extension, because TimescaleDB 2.32.2 does not support PostgreSQL 19 yet. No
custom PostgreSQL operand image is used.

The main cluster serves `postgresql-primary`. Tracearr uses
`postgresql-timescaledb-primary`.

TimescaleDB Community Edition is distributed under the Timescale License, not an
open-source license. It is used here for internal self-hosted operation only; do
not expose it as a database service to third parties. The CNCF `timescaledb-oss`
image contains only the Apache-2.0 core, which lacks the compression and continuous
aggregates that Tracearr requires.

The TimescaleDB and VectorChord images are community repackages in the
CloudNativePG extension layout. Pin them by tag and read their release notes
before updating; some VectorChord releases require an index rebuild and PostgreSQL
minor releases can break extension ABI compatibility.

### Application database lifecycle

Each application owns its `DatabaseRole` and `Database` through a
`postgresql-<user>` Helm release declared in the application template.
CloudNativePG generates the connection Secret named `postgresql-pguser-<user>`.
The platform PostgreSQL release only owns the clusters, backups, monitoring, and
`additionalUsers`.

Application databases and roles use `retain` reclaim policies. Deleting an
application object or disabling the application deletes the CNPG `Database` and
`DatabaseRole` objects but does not drop the underlying database, role, or data.
Re-enabling the application recreates the objects and adopts the retained
database. Data is lost only if the `Database` object is changed to
`databaseReclaimPolicy: delete`, or if the CNPG `Cluster` and its PVCs are
deleted. Both clusters use `local-path-ephemeral` storage, so cluster deletion
is destructive; keep object-store backups current.

### PostgreSQL backups

PostgreSQL uses CloudNativePG with the Barman Cloud plugin. Backups go to the
bucket configured in `applications.postgresql.remoteBackupLocation`. Create a
`postgresql-backup-credentials` Secret in the application namespace with
`ACCESS_KEY_ID` and `ACCESS_SECRET_KEY`; the region is read from
`applications.postgresql.remoteBackupLocation`.

Weekly full base backups run for both clusters, with WAL archived continuously
for point-in-time recovery. Barman Cloud object-store backups are full backups;
the previous local `repo2` incremental PVC tier is not reproduced. Use CSI
volume snapshots if you need a local backup copy.

### PostgreSQL migration from PGO

See [`POSTGRESQL_MIGRATION.md`](POSTGRESQL_MIGRATION.md) for the full cutover
runbook. CNPG cannot read the existing pgBackRest repository, so the migration
uses logical dump and restore into the PostgreSQL 19 main cluster and the
PostgreSQL 18.7 Tracearr cluster.

### PostgreSQL restore from scratch

Create a recovery `Cluster` that references the `postgresql-backup`
`ObjectStore`:

```yaml
apiVersion: postgresql.cnpg.io/v1
kind: Cluster
metadata:
  name: postgresql-restored
  namespace: default
spec:
  instances: 1
  imageCatalogRef:
    apiGroup: postgresql.cnpg.io
    kind: ImageCatalog
    name: postgresql
    major: 19
  storage:
    storageClass: local-path-ephemeral
    size: 10Gi
  postgresql:
    extensions:
      - name: pgvector
      - name: vchord
    shared_preload_libraries:
      - pg_stat_statements
      - vchord
  bootstrap:
    recovery:
      source: postgresql-backup
  externalClusters:
    - name: postgresql-backup
      plugin:
        name: barman-cloud.cloudnative-pg.io
        parameters:
          barmanObjectName: postgresql-backup
          serverName: postgresql
```

For Tracearr, use `major: 18`, the `timescaledb` extension, the
`postgresql-timescaledb-backup` ObjectStore, and the
`postgresql-timescaledb-primary` Service.

Once the recovered cluster is running, update the `postgresql-primary` Service
(managed by the original cluster) or the applications to point at the
recovered `-rw` service. The application Secrets are regenerated by External
Secrets; update them if the credentials differ.

### PostgreSQL point-in-time recovery

Add a `recoveryTarget` to the recovery `Cluster`:

```yaml
  bootstrap:
    recovery:
      source: postgresql-backup
      recoveryTarget:
        targetTime: "2026-12-06 12:00:00+00"
```

Apply the recovery `Cluster`; CloudNativePG replays WAL to the target time.
There is no in-place annotation on the existing cluster: point-in-time
recovery creates a new `Cluster`, and you cut over to it.

See the [CloudNativePG recovery reference](https://cloudnative-pg.io/docs/1.30/recovery).

### Velero

With an S3-compatible bucket configured, Velero and Kopia back up the cluster and selected volumes. Use Kopia or the Kopia UI to browse backed-up files, configured with the bucket, its `keyID` and `keySecret`, the repository encryption key, and the `kopia/default/` prefix. See the [Velero restore reference](https://velero.io/docs/v1.16/restore-reference/).

### Traefik TCP router

When using a TCP router, set proxy protocol version 2:

```
  proxyProtocol:
    version: 2
```
