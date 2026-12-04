{{- define "oro.labels" -}}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/part-of: oro-portal
{{- end }}
{{- define "oro.selector" -}}
{{ include "oro.labels" .root }}
app.kubernetes.io/component: {{ .component }}
{{- end }}
