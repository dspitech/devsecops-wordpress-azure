# Mémo de déploiement

Explications, jetons et dépannage : voir `README.md`, sections 9 à 17.
Prérequis : étapes 1 à 3 du README faites (outils, dépôt GitHub, jetons).

```bash
cd ~/devsecops-wordpress

# Infrastructure
echo "my_ip = \"$(curl -4 -s https://ifconfig.me)\"" > terraform/terraform.tfvars
terraform -chdir=terraform init
terraform -chdir=terraform plan -out tfplan
terraform -chdir=terraform apply tfplan

# Personnalisation et publication
bash scripts/personnaliser.sh
git add -A && git status --short          # aucun fichier secret
git commit -m "chore: configuration du deploiement" && git push -u origin main
gh run list --limit 3                     # annuler le run en attente : gh run cancel <ID>

# Configuration de la VM
cd ansible
ansible-galaxy collection install -r requirements.yml
cp group_vars/all/vault.yml.example group_vars/all/vault.yml
nano group_vars/all/vault.yml
ansible-vault encrypt group_vars/all/vault.yml
ansible-playbook playbook.yml --ask-vault-pass
cd ..

# Jeton SonarQube (terminal 1)
bash scripts/identifiants.sh
bash scripts/tunnel.sh sonarqube

# Secrets GitHub (terminal 2)
gh secret set SONAR_TOKEN
gh secret set WPSCAN_API_TOKEN
gh secret set SCAN_BYPASS_TOKEN < ansible/.secrets/scan_bypass_token
gh variable set WP_HOST --body "wp.$(terraform -chdir=terraform output -raw public_ip_address).nip.io"

# Pipeline 1 (ZAP et WPScan ignores), puis installer WordPress, puis pipeline 2
gh workflow run devsecops.yml && sleep 10 && gh run watch
git pull --rebase
```
