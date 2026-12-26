#!/usr/bin/env bash
# Tunnel SSH + port-forward vers les interfaces d'administration du cluster.
# Usage : scripts/tunnel.sh all
#         scripts/tunnel.sh <argocd|grafana|sonarqube|splunk|prometheus> [...]
# Ctrl+C ferme le tunnel ET les port-forward sur la VM.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TF_DIR="${ROOT}/terraform"
KEY="${TF_DIR}/devsecops_rsa"
USER_NAME="${SSH_USER:-labadmin}"

usage() { echo "Usage : $0 all | <argocd|grafana|sonarqube|splunk|prometheus> [...]" >&2; exit 1; }
[ "$#" -ge 1 ] || usage
if [ "$1" = "all" ]; then set -- argocd grafana sonarqube splunk prometheus; fi

FORWARDS=()
REMOTE_CMD='export KUBECONFIG=$HOME/.kube/config; trap '\''kill $(jobs -p) 2>/dev/null'\'' EXIT; trap '\''exit'\'' HUP INT TERM; '
URLS=""
for SERVICE in "$@"; do
  case "${SERVICE}" in
    argocd)     NS=argocd;     SVC=argocd-server;                    REMOTE=443;  LOCAL=8443; SCHEME=https ;;
    grafana)    NS=monitoring; SVC=kube-prometheus-stack-grafana;    REMOTE=80;   LOCAL=3000; SCHEME=http ;;
    sonarqube)  NS=sonarqube;  SVC=sonarqube-sonarqube;              REMOTE=9000; LOCAL=9000; SCHEME=http ;;
    splunk)     NS=splunk;     SVC=splunk;                           REMOTE=8000; LOCAL=8000; SCHEME=http ;;
    prometheus) NS=monitoring; SVC=kube-prometheus-stack-prometheus; REMOTE=9090; LOCAL=9090; SCHEME=http ;;
    *) usage ;;
  esac
  # Port decale sur la VM (+10000) pour eviter les conflits avec ce qui y ecoute deja
  VM_PORT=$((LOCAL + 10000))
  FORWARDS+=(-L "127.0.0.1:${LOCAL}:127.0.0.1:${VM_PORT}")
  REMOTE_CMD+="kubectl -n ${NS} port-forward --address 127.0.0.1 svc/${SVC} ${VM_PORT}:${REMOTE} & "
  URLS+="  ${SERVICE} : ${SCHEME}://127.0.0.1:${LOCAL}"$'\n'
done
REMOTE_CMD+='wait'

IP="$(terraform -chdir="${TF_DIR}" output -raw public_ip_address)"
printf 'Interfaces (Ctrl+C pour fermer) :\n%s' "${URLS}"
exec ssh -t -i "${KEY}" -o StrictHostKeyChecking=accept-new -o ExitOnForwardFailure=yes \
  "${FORWARDS[@]}" "${USER_NAME}@${IP}" "${REMOTE_CMD}"
