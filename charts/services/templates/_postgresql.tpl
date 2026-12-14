{{- define "postgresql.host" -}}
postgresql-primary
{{- end -}}

{{- define "postgresql.secretName" -}}
  {{- printf "postgresql-pguser-%s" .user -}}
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
