{{/* Image complète « repo:tag » d'un composant (api ou web) */}}
{{- define "padel365.image" -}}
{{ .image.repo }}:{{ .image.tag | default "latest" }}
{{- end }}

{{/* Étiquettes communes recommandées par Kubernetes */}}
{{- define "padel365.labels" -}}
app.kubernetes.io/part-of: padel365
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version }}
{{- end }}

{{/* Nom du secret contenant le mot de passe de la base */}}
{{- define "padel365.dbSecret" -}}
{{- if .Values.db.existingSecret -}}
{{ .Values.db.existingSecret }}
{{- else -}}
padel365-db
{{- end -}}
{{- end }}

{{/* URL JDBC : base du chart ou base externe */}}
{{- define "padel365.jdbcUrl" -}}
{{- if .Values.db.externalUrl -}}
{{ .Values.db.externalUrl }}
{{- else -}}
jdbc:postgresql://padel365-db:5432/{{ .Values.db.name }}
{{- end -}}
{{- end }}
