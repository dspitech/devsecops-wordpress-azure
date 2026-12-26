#!/usr/bin/env bash
# Inscrit votre compte GitHub et l'adresse du site dans les fichiers du projet.
# Peut etre relance apres une reconstruction (nouvelle IP).
# Usage : scripts/personnaliser.sh [compte_github] [nom_du_site]
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

OWNER="${1:-$(gh api user -q .login)}"
HOST="${2:-wp.$(terraform -chdir=terraform output -raw public_ip_address).nip.io}"
[[ "$OWNER" =~ ^[A-Za-z0-9-]+$ ]] || { echo "Compte GitHub invalide : $OWNER" >&2; exit 1; }
[[ "$HOST" =~ ^[A-Za-z0-9.-]+$ ]] || { echo "Nom de site invalide : $HOST" >&2; exit 1; }

sed -i "s#ghcr.io/[^/]*/devsecops-wordpress#ghcr.io/${OWNER,,}/devsecops-wordpress#" charts/wordpress-stack/values.yaml
sed -i "s/^  host: .*/  host: ${HOST}/" charts/wordpress-stack/values.yaml
sed -i "s#github.com/[^/]*/devsecops-wordpress#github.com/${OWNER}/devsecops-wordpress#" gitops/argocd-application.yaml app/Dockerfile
sed -i "s/^github_owner: [^ ]*/github_owner: ${OWNER}/" ansible/group_vars/all/main.yml
sed -i "s/@[A-Za-z0-9_-]\+$/@${OWNER}/" .github/CODEOWNERS
sed -i "s/name: CHANGE_ME/name: ${OWNER}/" charts/wordpress-stack/Chart.yaml
echo "Compte : ${OWNER}"
echo "Site   : http://${HOST}"
