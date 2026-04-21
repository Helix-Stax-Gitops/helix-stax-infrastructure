{{/*
helix-chat Helm chart helpers
*/}}

{{- define "helix-chat.name" -}}
{{- .Chart.Name }}
{{- end }}

{{- define "helix-chat.fullname" -}}
{{- .Chart.Name }}
{{- end }}

{{- define "helix-chat.labels" -}}
helm.sh/chart: {{ .Chart.Name }}-{{ .Chart.Version }}
app.kubernetes.io/name: {{ include "helix-chat.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Values.image.tag | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "helix-chat.selectorLabels" -}}
app.kubernetes.io/name: {{ include "helix-chat.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{- define "helix-chat.serviceAccountName" -}}
{{- .Values.serviceAccount.name | default (include "helix-chat.fullname" .) }}
{{- end }}
