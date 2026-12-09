{{- define "expenses.labels" -}}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/part-of: expenses
{{- end }}
{{- define "expenses.selector" -}}
{{ include "expenses.labels" .root }}
app.kubernetes.io/component: {{ .component }}
{{- end }}
