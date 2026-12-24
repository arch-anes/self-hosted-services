{{- define "postgresql.host" -}}
postgresql-primary
{{- end -}}

{{- define "postgresql.secretName" -}}
  {{- printf "postgresql-pguser-%s" .user -}}
{{- end -}}

{{- define "postgresql.databaseRole" -}}
  {{- $root := .root -}}
  {{- $user := .user -}}
apiVersion: postgresql.cnpg.io/v1
kind: DatabaseRole
metadata:
  name: {{ printf "postgresql-role-%s" $user | quote }}
  namespace: {{ $root.Values.applicationsNamespace | quote }}
spec:
  cluster:
    name: postgresql-cnpg
  name: {{ $user | quote }}
  login: true
  databaseRoleReclaimPolicy: retain
  clientCertificate:
    enabled: true
  password:
    mode: generate
    secret: {{ printf "postgresql-cnpg-pguser-%s" $user | quote }}
{{- end -}}

{{- define "postgresql.database" -}}
  {{- $root := .root -}}
  {{- $user := .user -}}
  {{- $database := .database -}}
apiVersion: postgresql.cnpg.io/v1
kind: Database
metadata:
  name: {{ printf "postgresql-%s" ($database.name | replace "_" "-") | quote }}
  namespace: {{ $root.Values.applicationsNamespace | quote }}
spec:
  cluster:
    name: postgresql-cnpg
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

{{- define "postgresql.app" -}}
  {{- $root := .root -}}
  {{- $user := .user -}}
  {{- $databaseNames := .databases | default (list $user) -}}
  {{- $extensions := .extensions | default (list) -}}
  {{- $objects := list -}}
  {{- $objects = append $objects (include "postgresql.databaseRole" (dict "root" $root "user" $user) | fromYaml) -}}
  {{- range $index, $name := $databaseNames -}}
    {{- $database := dict "name" $name -}}
    {{- if and (eq $index 0) $extensions -}}
      {{- $database = merge $database (dict "extensions" $extensions) -}}
    {{- end -}}
    {{- $objects = append $objects (include "postgresql.database" (dict "root" $root "user" $user "database" $database) | fromYaml) -}}
  {{- end -}}
  {{- $objects | toYaml -}}
{{- end -}}

{{- define "postgresql.appUsers" -}}
  {{- $users := list -}}
  {{- if (include "app.enabled" (list . "authentik")) -}}
    {{- $users = append $users (dict "name" "authentik" "databases" (list "authentik")) -}}
  {{- end -}}
  {{- if (include "app.enabled" (list . "bazarr")) -}}
    {{- $users = append $users (dict "name" "bazarr" "databases" (list "bazarr")) -}}
  {{- end -}}
  {{- if (include "app.enabled" (list . "chaptarr")) -}}
    {{- $users = append $users (dict "name" "chaptarr" "databases" (list "chaptarr-main" "chaptarr-log" "chaptarr-cache")) -}}
  {{- end -}}
  {{- if (include "app.enabled" (list . "forgejo")) -}}
    {{- $users = append $users (dict "name" "forgejo" "databases" (list "forgejo")) -}}
  {{- end -}}
  {{- if (include "app.enabled" (list . "gotify")) -}}
    {{- $users = append $users (dict "name" "gotify" "databases" (list "gotify")) -}}
  {{- end -}}
  {{- if (include "app.enabled" (list . "home_assistant")) -}}
    {{- $users = append $users (dict "name" "home-assistant" "databases" (list "home-assistant")) -}}
  {{- end -}}
  {{- if (include "app.enabled" (list . "homebox")) -}}
    {{- $users = append $users (dict "name" "homebox" "databases" (list "homebox")) -}}
  {{- end -}}
  {{- if (include "app.enabled" (list . "immich")) -}}
    {{- $users = append $users (dict "name" "immich" "databases" (list "immich")) -}}
  {{- end -}}
  {{- if (include "app.enabled" (list . "lidarr")) -}}
    {{- $users = append $users (dict "name" "lidarr" "databases" (list "lidarr_log" "lidarr_main")) -}}
  {{- end -}}
  {{- if (include "app.enabled" (list . "miniflux")) -}}
    {{- $users = append $users (dict "name" "miniflux" "databases" (list "miniflux")) -}}
  {{- end -}}
  {{- if (include "app.enabled" (list . "n8n")) -}}
    {{- $users = append $users (dict "name" "n8n" "databases" (list "n8n")) -}}
  {{- end -}}
  {{- if (include "app.enabled" (list . "netbox")) -}}
    {{- $users = append $users (dict "name" "netbox" "databases" (list "netbox")) -}}
  {{- end -}}
  {{- if (include "app.enabled" (list . "nextcloud")) -}}
    {{- $users = append $users (dict "name" "nextcloud" "databases" (list "nextcloud")) -}}
  {{- end -}}
  {{- if (include "app.enabled" (list . "obico")) -}}
    {{- $users = append $users (dict "name" "obico" "databases" (list "obico")) -}}
  {{- end -}}
  {{- if (include "app.enabled" (list . "odoo")) -}}
    {{- $users = append $users (dict "name" "odoo" "databases" (list "odoo")) -}}
  {{- end -}}
  {{- if (include "app.enabled" (list . "open_webui")) -}}
    {{- $users = append $users (dict "name" "open-webui" "databases" (list "open-webui")) -}}
  {{- end -}}
  {{- if (include "app.enabled" (list . "pgadmin4")) -}}
    {{- $users = append $users (dict "name" "pgadmin4" "databases" (list "pgadmin4")) -}}
  {{- end -}}
  {{- if (include "app.enabled" (list . "prowlarr")) -}}
    {{- $users = append $users (dict "name" "prowlarr" "databases" (list "prowlarr_log" "prowlarr_main")) -}}
  {{- end -}}
  {{- if (include "app.enabled" (list . "radarr")) -}}
    {{- $users = append $users (dict "name" "radarr" "databases" (list "radarr_log" "radarr_main")) -}}
  {{- end -}}
  {{- if (include "app.enabled" (list . "sonarr")) -}}
    {{- $users = append $users (dict "name" "sonarr" "databases" (list "sonarr_log" "sonarr_main")) -}}
  {{- end -}}
  {{- if (include "app.enabled" (list . "speedtest_tracker")) -}}
    {{- $users = append $users (dict "name" "speedtest-tracker" "databases" (list "speedtest-tracker")) -}}
  {{- end -}}
  {{- if (include "app.enabled" (list . "sparkyfitness")) -}}
    {{- $users = append $users (dict "name" "sparkyfitness" "databases" (list "sparkyfitness")) -}}
  {{- end -}}
  {{- if (include "app.enabled" (list . "stalwart")) -}}
    {{- $users = append $users (dict "name" "stalwart" "databases" (list "stalwart")) -}}
  {{- end -}}
  {{- if (include "app.enabled" (list . "tracearr")) -}}
    {{- $users = append $users (dict "name" "tracearr" "databases" (list "tracearr")) -}}
  {{- end -}}
  {{- if (include "app.enabled" (list . "vaultwarden")) -}}
    {{- $users = append $users (dict "name" "vaultwarden" "databases" (list "vaultwarden")) -}}
  {{- end -}}
  {{- if (include "app.enabled" (list . "wakapi")) -}}
    {{- $users = append $users (dict "name" "wakapi" "databases" (list "wakapi")) -}}
  {{- end -}}
  {{- if (include "app.enabled" (list . "woodpecker")) -}}
    {{- $users = append $users (dict "name" "woodpecker" "databases" (list "woodpecker")) -}}
  {{- end -}}
  {{- $users | toYaml -}}
{{- end -}}

{{- define "postgresql.importUsers" -}}
  {{- $users := list -}}
  {{- range $user := include "postgresql.appUsers" . | fromYamlArray -}}
    {{- if ne $user.name "tracearr" -}}
      {{- $users = append $users $user -}}
    {{- end -}}
  {{- end -}}
  {{- $users | toYaml -}}
{{- end -}}

{{- define "postgresql.importDatabases" -}}
  {{- $databases := list -}}
  {{- range $user := include "postgresql.importUsers" . | fromYamlArray -}}
    {{- range $user.databases -}}
      {{- $databases = append $databases . -}}
    {{- end -}}
  {{- end -}}
  {{- $databases | uniq | toYaml -}}
{{- end -}}

{{- define "postgresql.importRoles" -}}
  {{- $roles := list -}}
  {{- range $user := include "postgresql.importUsers" . | fromYamlArray -}}
    {{- $roles = append $roles $user.name -}}
  {{- end -}}
  {{- $roles | uniq | toYaml -}}
{{- end -}}

{{- define "postgresql.tlsPersistence" -}}
postgresql-certs:
  enabled: true
  type: secret
  objectName: postgresql-cluster-cert
  expandObjectName: false
  mountPath: /etc/postgres/tls
  readOnly: true
  defaultMode: "0400"
{{- end -}}

{{- define "postgresql.tlsVolume" -}}
- name: {{ .name | default "postgresql-certs" }}
  secret:
    secretName: postgresql-cluster-cert
    defaultMode: 0400
{{- end -}}

{{- define "postgresql.tlsMount" -}}
- name: {{ .name | default "postgresql-certs" }}
  mountPath: {{ .mountPath | default "/etc/postgres/tls" }}
  readOnly: true
{{- end -}}
