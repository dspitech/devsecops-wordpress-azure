{{/* Nom de base des ressources : le nom de la release */}}
{{- define "wordpress-stack.name" -}}
{{- .Release.Name | trunc 40 | trimSuffix "-" -}}
{{- end -}}

{{- define "wordpress-stack.mariadbName" -}}
{{- printf "%s-mariadb" (include "wordpress-stack.name" .) -}}
{{- end -}}

{{- define "wordpress-stack.secretName" -}}
{{- default (printf "%s-credentials" (include "wordpress-stack.name" .)) .Values.secrets.existingSecret -}}
{{- end -}}

{{- define "wordpress-stack.labels" -}}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
app.kubernetes.io/part-of: devsecops-wordpress
{{- end -}}

{{- define "wordpress-stack.wpSelector" -}}
app.kubernetes.io/name: wordpress
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}

{{- define "wordpress-stack.dbSelector" -}}
app.kubernetes.io/name: mariadb
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}

{{- define "wordpress-stack.siteUrl" -}}
{{- if .Values.wordpress.siteUrl -}}
{{- .Values.wordpress.siteUrl -}}
{{- else if .Values.ingress.tls.enabled -}}
{{- printf "https://%s" .Values.ingress.host -}}
{{- else -}}
{{- printf "http://%s" .Values.ingress.host -}}
{{- end -}}
{{- end -}}
