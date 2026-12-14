{{- define "postgresql.host" -}}
postgresql-cnpg-primary
{{- end -}}

{{- define "postgresql.secretName" -}}
  {{- printf "postgresql-cnpg-pguser-%s" .user -}}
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

{{- define "postgresql.tlsPersistence" -}}
postgresql-certs:
  enabled: true
  type: projected
  mountPath: /etc/postgres/tls
  readOnly: true
  defaultMode: "0400"
  sources:
    - secret:
        objectName: postgresql-cnpg-ca
        expandObjectName: false
        items:
          - key: ca.crt
            path: ca.crt
    - secret:
        objectName: postgresql-role-{{ .user }}-client-cert
        expandObjectName: false
        items:
          - key: tls.crt
            path: tls.crt
          - key: tls.key
            path: tls.key
{{- end -}}

{{- define "postgresql.tlsVolume" -}}
- name: {{ .name | default "postgresql-certs" }}
  projected:
    defaultMode: 0400
    sources:
      - secret:
          name: postgresql-cnpg-ca
          items:
            - key: ca.crt
              path: ca.crt
      - secret:
          name: postgresql-role-{{ .user }}-client-cert
          items:
            - key: tls.crt
              path: tls.crt
            - key: tls.key
              path: tls.key
{{- end -}}

{{- define "postgresql.tlsMount" -}}
- name: {{ .name | default "postgresql-certs" }}
  mountPath: {{ .mountPath | default "/etc/postgres/tls" }}
  readOnly: true
{{- end -}}
