# Services Chart Agent Guide

This guide applies to the `charts/services` subtree. Follow the repository-wide
[`AGENTS.md`](../../AGENTS.md) as well.

## 1. Chart and Resource Layout

- You MUST keep each application's resources in one file under the directory
  matching its ownership and lifecycle:
  `templates/{kube-system,platform,applications}/<app_name>.yaml`.
- Shared helpers and test fixtures MAY remain directly under `templates/`.
- You MUST use structured YAML objects under `spec.values` for value overrides.
  You MUST NOT use `valuesContent`.
- You SHOULD prefer the k3s-native `HelmChart` CRD over plain Kubernetes
  resources so the Helm Controller can retry reconciliation.
- If an upstream chart can wrap non-native resources through a mechanism such
  as `extraResources`, you SHOULD use it. Otherwise, you MUST document the
  dependency clearly or enforce it with `app.require`.

## 2. Template Helpers

- You MUST gate every application template with `app.enabled` and declare hard
  dependencies with `app.require`.
- Treat the helper definitions in
  [`templates/_helpers.tpl`](templates/_helpers.tpl) as authoritative.
- Helm's `include` function always returns a string. Boolean predicate helpers
  return `"true"` or an empty string so they remain safe in conditions. When
  rendering them into YAML fields, you MUST default empty output to `false`,
  for example:

  ```gotemplate
  enabled: {{ include "metrics.enabled" . | default false }}
  ```

- Application-specific values MUST be declared under `applications.<app>` in
  [`values.yaml`](values.yaml) with their defaults and read directly in
  templates, for example `.Values.applications.<app>.gpu_vendor`. You MUST NOT
  add generic inclusion helpers solely to expose per-application values. The
  `private` value is the exception: resolve it through the `app.private` helper
  so `makeAllApplicationsPrivateByDefault` applies.
- Follow [`templates/nextcloud.yaml`](templates/nextcloud.yaml) as the reference
  for application gating and dependency declarations.
- You MUST declare GPU resources through `gpu.device`. Follow
  [`templates/immich.yaml`](templates/immich.yaml) as the reference and do not
  duplicate vendor mapping or driver checks in application templates.
- Implement VPN routing through the helper defined in
  [`templates/_tunnel.tpl`](templates/_tunnel.tpl). Follow
  [`templates/joal.yaml`](templates/joal.yaml) as the reference integration.

## 3. Workload Configuration

### 3.1 Reloads and Resources

- You MUST add a workload-level Reloader annotation to Deployments,
  StatefulSets, and DaemonSets whose running containers receive configuration
  through a ConfigMap or Secret environment variable. Use
  `reloader.stakater.com/auto: "true"` by default. Use a narrower
  `secret.reloader.stakater.com/*` or `configmap.reloader.stakater.com/*`
  annotation only when the triggering resources are intentionally limited.
- You MUST audit each rendered workload, not only the source template file.
  Upstream charts can create several workloads from one HelmChart, and OCI
  chart references must be matched to their chart cache by the final path
  component. Check every rendered Deployment, StatefulSet, and DaemonSet for
  environment and `envFrom` references before deciding whether an annotation
  is needed.
- You MUST confirm that a referenced ConfigMap or Secret is used by the
  running application. Do not add Reloader for environment variables that an
  inherited chart value passes to a component but the component does not use,
  or for a Secret used only by a registration or setup init container when it
  is not runtime configuration.
- You SHOULD NOT add Reloader solely for file-mounted ConfigMaps or Secrets.
  Kubernetes updates those files automatically, and a restart is unnecessary.
- You MUST verify that the selected upstream chart value renders the
  annotation on workload metadata. Do not add unsupported values such as
  `server.annotations` when the chart ignores them. If an upstream chart
  consumes Secret environment variables but exposes no workload annotation
  value, record it as an upstream limitation and use an upstream fix or a
  maintained chart fork rather than an ineffective override.
- Dedicated unit tests are not required for simple values-only Reloader
  annotation changes. Validate the rendered workload and run the standard
  chart checks; retain unit tests for helper logic or other behavior that
  cannot be verified from rendered output.
- You MUST NOT set CPU limits. For TrueCharts or TrueForge charts, set the CPU
  limit to `0` in the shared resources and in every container-level resource
  override, including sidecars. Verify the rendered workloads contain no
  `limits.cpu`. See [Stop using CPU limits][cpu-limits] for the rationale.

### 3.2 Backups

Applications MUST support Velero/Kopia backups. Annotate pods with the volumes
that contain persistent application data, for example:

```yaml
backup.velero.io/backup-volumes: "vol1,vol2"
```

### 3.3 Scheduling and Storage

- You MUST use node selectors or affinity when a workload has a specific
  placement requirement:
  - You MUST use `nas: "true"` for storage-heavy applications.
  - You MUST use `public: "true"` for services receiving external traffic.
  - You MUST use the `dedicated=ai:NoSchedule` taint for AI/ML workloads.
- Let the installed GPU operators manage GPU placement and allocation. You
  MUST NOT add manual GPU node labels.
- You MUST use `local-path-persistent-namespaced` for persistent,
  tenant-isolated data.
- You MUST use `local-path-ephemeral` for transient data.
- You MUST NOT use `hostPath` volumes.
- Every chart that uses the TrueCharts `common` library MUST set
  `podOptions.defaultAffinity: false`, including charts hosted in other chart
  repositories. The library's required PVC pod affinity can leave the first
  workload pod in `Pending` when no matching pod exists.

## 4. Application Integration

Implement the shared-service choices in the root guide as follows:

- You SHOULD enable metrics with the `metrics.enabled` helper when supported.
- You MUST use the `tunnel.deployment.container` sidecar helper from
  `_tunnel.tpl` for VPN routing.
- You MUST add Authentik blueprints to `templates/authentik.yaml` or provide
  them through `extraManifests`.
- TrueCharts and TrueForge integrations MAY provide Authentik blueprints
  through ConfigMap values.
- You MUST use the `ldap.base_dn` helper when LDAP is required.

## 5. Secrets and Database Connectivity

- You MUST use `ExternalSecret` or `ClusterGenerator` for dynamically managed
  non-PostgreSQL secrets.
- When a user must create a secret manually, you MUST include a commented-out
  `Secret` manifest as a reference.
- CloudNativePG manages PostgreSQL users and databases through `DatabaseRole`
  and `Database` resources. `Database.spec.owner` MUST name the application
  user; do not fix ownership with init SQL.
- Each application MUST own its `DatabaseRole` and `Database` through
  `postgresql.app`. CloudNativePG generates the connection Secret. The platform
  chart MUST NOT generate application database resources; it only owns the
  clusters, backups, monitoring, and
  `applications.postgresql.additionalUsers`.
- Application databases and roles use `retain` reclaim policies. Deleting an
  application MUST NOT drop its database or role. Data loss requires an
  explicit `delete` policy or deletion of the CNPG `Cluster` and its PVCs.
- Use the official CloudNativePG minimal operand image. Add extensions through
  the `ImageCatalog` `extensions` list and `Cluster.spec.postgresql.extensions`;
  do not build a custom PostgreSQL operand image.
- The main cluster uses PostgreSQL 19. Tracearr stays on PostgreSQL 18 because
  TimescaleDB 2.32 does not support 19.
- PostgreSQL clusters with `highAvailability: true` MUST enable
  `postgresql.synchronous` with `method: any`, `number: 1`, and
  `dataDurability: preferred`.
- Tracearr requires TimescaleDB compression and continuous aggregates, so use
  the TimescaleDB Community Edition extension image, not the Apache-2.0
  `timescaledb-oss` image. The Timescale License permits internal use but
  prohibits offering TimescaleDB as a managed service to third parties.
- When an upstream project has no CloudNativePG-layout extension image, a
  community repackage MAY be used if pinned by tag.
- Image Volume Extensions require Kubernetes 1.35 or later. Keep the k3s
  release at or above that version.
- PostgreSQL database passwords MUST be generated by
  `DatabaseRole.password.mode: generate`, not set in values or External
  Secrets. The generated `kubernetes.io/basic-auth` Secret MUST be named
  `postgresql-pguser-<user>`; application templates use its `username` and
  `password` keys.
- CloudNativePG enforces TLS. You MUST NOT weaken it. Configure clients with
  their native TLS environment variables, such as `PGSSLMODE="verify-full"`,
  and mount `ca.crt` from the matching cluster certificate Secret.
- Applications MUST connect through a CloudNativePG `rw` Service alias:
  `postgresql-primary`, or `postgresql-timescaledb-primary` for Tracearr.
- You MUST use `external-secrets.io/v1` for non-PostgreSQL secrets. You MUST
  NOT introduce the deprecated `v1beta1` API.

## 6. Ingress and Homer Discovery

`homer-operator` discovers Ingress resources automatically. Every included
Ingress MUST have:

- `homer.service.name`: dashboard group name, such as `Media`.
- `homer.item.name`: display name.
- `homer.item.logo`: URL to a square logo; SVG is preferred.

An Ingress intentionally hidden from the dashboard MUST instead include
`homer.item.excluded: "true"` to prevent clutter.

Intranet-only access is controlled per application with
`applications.<app>.private`. When unset, it defaults to
`makeAllApplicationsPrivateByDefault`. Every Ingress MUST resolve privacy
through the `app.private` helper. Set `private: true` when the application
exposes potentially dangerous capabilities, such as cluster or infrastructure
control. Set `private: false` only to expose an application publicly when the
global default is true. Keep admin and system endpoints protected regardless.

The following annotations are optional:

- `homer.service.icon`
- `homer.service.rank`
- `homer.item.rank`
- `homer.item.type`

## 7. Observability

- You MUST add Grafana dashboards for application metrics to
  `templates/prometheus.yaml`.
- In a `ServiceMonitor`, you SHOULD relabel `instance` to the stable
  `__meta_kubernetes_pod_name` value. This avoids time-series churn when pods
  restart.
- Loki node logs use `node_name`, not the kube-state-metrics-style `node`
  label. Query `node_name` before concluding that syslog or kernel streams are
  missing.

## 8. Dependency Management

- You MUST express container images with conventional `repository` and `tag`
  fields so Renovate's regex managers can detect them.
- CloudNativePG `ImageCatalog` images are the exception: pin the operand and
  every extension image by tag, and update them together. PostgreSQL minor
  releases can break extension ABI compatibility, so independent Renovate
  updates are unsafe.
- The CNPG 1.31 RC is installed with the stable chart (`image.tag:
  1.31.0-rc2`, `crds.create: false`); `roles/kubernetes_apps` applies the
  1.31 CRDs. Remove this workaround when the 1.31 chart is released.
- You MUST use the `oci://` prefix in the `chart` field for OCI Helm charts.
- You MUST check the latest published chart version in the upstream OCI
  registry before adding or updating an application. Chart and application
  versions can diverge.
- You MUST keep Helm dependencies discoverable through the `chart`, `repo`, and
  `version` fields used by Renovate.
- You SHOULD run `scripts/check-helm-chart-values.py` from the repository root
  when adding or updating a chart. The script updates the local chart cache,
  regenerates schemas when their chart or generator changes, and validates the
  configured values. Store the upstream defaults in
  `.cache/upstream-charts/<chartname>/values.yaml`.

## 9. Validation

- Any helper change MUST include `helm-unittest` coverage in
  `tests/<topic>_test.yaml`.
- Helper test fixtures MUST follow the gated pattern in
  [`templates/tests-helpers-fixture.yaml`](templates/tests-helpers-fixture.yaml),
  with assertions in [`tests/helpers_test.yaml`](tests/helpers_test.yaml). This
  keeps ordinary `helm template` and `helm lint` runs valid.
- After changing helpers, verify with `helm unittest charts/services` from the
  repository root. This local, non-mutating validation does not require
  explicit permission under the root guide.

### 9.1 Values schema

- `values.schema.json` is the source of truth for the chart values. Keep types,
  descriptions, and enums there rather than duplicating prose comments in
  `values.yaml`.
- `values.yaml` MUST keep the `yaml-language-server` modeline and the
  commented-out optional fields under `applications`. Explanatory prose belongs
  in the schema.
- When adding a top-level value, add it to the schema `properties` and the root
  `required` list. Keep `testFixtures` optional and last; it is test-only.
- When adding an application, add it to `values.yaml` and the schema
  `propertyNames.enum`.

## 10. Label-Driven Egress Isolation

- Network policies live in [`templates/applications/networkpolicies.yaml`](templates/applications/networkpolicies.yaml).
- Opt in with capability labels; unlabelled pods stay unrestricted and labels combine:
  - `networking.arch-anes.io/egress.ai: "true"` — same-namespace `ai` peers and the internet.
  - `networking.arch-anes.io/egress.db: "true"` — PostgreSQL in the same namespace.
- Label a service `networking.arch-anes.io/egress-service.ai: "true"` to let `ai` pods reach it; this does not isolate the service.
- Select by label, never by pod name. Add a capability label and policy for new groups.
- Workloads that execute model output or user-supplied code SHOULD opt in.

[cpu-limits]: https://home.robusta.dev/blog/stop-using-cpu-limits
