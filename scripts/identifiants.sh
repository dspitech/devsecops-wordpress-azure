#!/usr/bin/env bash
# Affiche les identifiants des interfaces. A ne jamais copier dans un ticket ou un chat.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
S="${ROOT}/ansible/.secrets"
[ -d "$S" ] || { echo "Aucun secret : lancez d'abord le playbook Ansible." >&2; exit 1; }
echo "Grafana    admin / $(cat "$S/grafana_admin")"
echo "SonarQube  admin / $(cat "$S/sonarqube_admin")_Aa1"
echo "Splunk     admin / $(cat "$S/splunk_admin")"
IP="$(terraform -chdir="${ROOT}/terraform" output -raw public_ip_address)"
ARGO="$(ssh -i "${ROOT}/terraform/devsecops_rsa" -o StrictHostKeyChecking=accept-new "${SSH_USER:-labadmin}@${IP}" \
  "KUBECONFIG=\$HOME/.kube/config kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d" || true)"
echo "Argo CD    admin / ${ARGO:-<indisponible : voir README>}"
echo "WordPress  compte choisi pendant l'installation"
