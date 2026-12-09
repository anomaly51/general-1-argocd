{{- define "notes.labels" -}}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/part-of: notes-portal
{{- end }}
{{- define "notes.selector" -}}
{{ include "notes.labels" .root }}
app.kubernetes.io/component: {{ .component }}
{{- end }}
