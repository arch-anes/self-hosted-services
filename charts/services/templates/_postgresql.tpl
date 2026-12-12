{{- /*
Additional PostgreSQL users configured through values. Application users are
owned by their application templates through "postgresql.app".
*/ -}}
{{- define "postgresql.additionalUsers" -}}
  {{- $users := list -}}
  {{- range .Values.applications.postgresql.additionalUsers -}}
    {{- $databases := list -}}
    {{- range .databases -}}
      {{- $databases = append $databases (dict "name" .) -}}
    {{- end -}}
    {{- $users = append $users (dict "name" .name "databases" $databases) -}}
  {{- end -}}
  {{- $users | toYaml -}}
{{- end -}}

{{- define "postgresql.clusterName" -}}
postgresql
{{- end -}}

{{- define "postgresql.secretName" -}}
  {{- printf "postgresql-pguser-%s" . -}}
{{- end -}}

{{- define "postgresql.databaseRoleResourceName" -}}
  {{- printf "postgresql-role-%s" . -}}
{{- end -}}

{{- define "postgresql.databaseResourceName" -}}
  {{- printf "postgresql-%s" (. | replace "_" "-") -}}
{{- end -}}

{{- define "postgresql.databaseRole" -}}
  {{- $root := .root -}}
  {{- $user := .user -}}
  {{- $cluster := .cluster | default (include "postgresql.clusterName" $root) -}}
apiVersion: postgresql.cnpg.io/v1
kind: DatabaseRole
metadata:
  name: {{ include "postgresql.databaseRoleResourceName" $user | quote }}
  namespace: {{ $root.Values.applicationsNamespace | quote }}
spec:
  cluster:
    name: {{ $cluster | quote }}
  name: {{ $user | quote }}
  login: true
  databaseRoleReclaimPolicy: retain
  password:
    mode: generate
    secret: {{ include "postgresql.secretName" $user | quote }}
{{- end -}}

{{- define "postgresql.database" -}}
  {{- $root := .root -}}
  {{- $user := .user -}}
  {{- $database := .database -}}
  {{- $cluster := .cluster | default (include "postgresql.clusterName" $root) -}}
apiVersion: postgresql.cnpg.io/v1
kind: Database
metadata:
  name: {{ include "postgresql.databaseResourceName" $database.name | quote }}
  namespace: {{ $root.Values.applicationsNamespace | quote }}
spec:
  cluster:
    name: {{ $cluster | quote }}
  name: {{ $database.name | quote }}
  owner: {{ $user | quote }}
  databaseReclaimPolicy: retain
  {{- with $database.extensions }}
  extensions:
    {{- range . }}
    - name: {{ . | quote }}
    {{- end }}
  {{- end }}
{{- end -}}

{{- /*
HelmChart that makes one application the owner of its PostgreSQL role and
databases. CloudNativePG generates the connection Secret.
*/ -}}
{{- define "postgresql.app" -}}
  {{- $root := .root -}}
  {{- $user := .user -}}
  {{- $cluster := .cluster | default (include "postgresql.clusterName" $root) -}}
  {{- $databaseNames := .databases | default (list $user) -}}
  {{- $extensions := .extensions | default (list) -}}
  {{- $objects := list -}}
  {{- $objects = append $objects (include "postgresql.databaseRole" (dict "root" $root "user" $user "cluster" $cluster) | fromYaml) -}}
  {{- range $index, $name := $databaseNames -}}
    {{- $database := dict "name" $name -}}
    {{- if and (eq $index 0) $extensions -}}
      {{- $database = merge $database (dict "extensions" $extensions) -}}
    {{- end -}}
    {{- $objects = append $objects (include "postgresql.database" (dict "root" $root "user" $user "database" $database "cluster" $cluster) | fromYaml) -}}
  {{- end -}}
---
apiVersion: helm.cattle.io/v1
kind: HelmChart
metadata:
  name: {{ printf "postgresql-%s" $user | quote }}
  namespace: {{ $root.Values.applicationsNamespace | quote }}
spec:
  chart: generic
  repo: https://arch-anes.github.io/charts
  version: 0.2.1
  targetNamespace: {{ $root.Values.applicationsNamespace | quote }}
  failurePolicy: abort
  takeOwnership: true
  serverSide: "true"
  forceConflicts: false
  values:
    objects:
{{ $objects | toYaml | indent 6 }}
{{- end -}}

{{- /*
Standard resource set for additional PostgreSQL users.
*/ -}}
{{- define "postgresql.resources" -}}
  {{- $root := . -}}
  {{- $users := include "postgresql.additionalUsers" $root | fromYamlArray -}}
  {{- $resources := list -}}
  {{- range $user := $users -}}
    {{- $resources = append $resources (include "postgresql.databaseRole" (dict "root" $root "user" $user.name) | fromYaml) -}}
  {{- end -}}
  {{- range $user := $users -}}
    {{- range $database := $user.databases -}}
      {{- $resources = append $resources (include "postgresql.database" (dict "root" $root "user" $user.name "database" $database) | fromYaml) -}}
    {{- end -}}
  {{- end -}}
  {{- if $resources }}
    {{- $resources | toYaml -}}
  {{- end -}}
{{- end -}}
