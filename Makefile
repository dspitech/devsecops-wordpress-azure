SHELL := /bin/bash
TF_DIR := terraform
ANSIBLE_DIR := ansible
# Force la configuration, meme si le repertoire est modifiable par tous
export ANSIBLE_CONFIG := $(CURDIR)/ansible/ansible.cfg

.DEFAULT_GOAL := help

.PHONY: help
help: ## Affiche cette aide
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  %-18s %s\n", $$1, $$2}'

## ---------- Terraform ----------
.PHONY: tf-init tf-plan tf-apply tf-destroy
tf-init: ## terraform init
	cd $(TF_DIR) && terraform init

tf-plan: ## terraform plan
	cd $(TF_DIR) && terraform fmt -check && terraform validate && terraform plan -out tfplan

tf-apply: ## terraform apply du dernier plan
	cd $(TF_DIR) && terraform apply tfplan

tf-destroy: ## Detruit toute l'infrastructure Azure
	cd $(TF_DIR) && terraform destroy

## ---------- Ansible ----------
.PHONY: ansible-deps ansible-ping ansible-check ansible-run ansible-hardening ansible-platform ansible-runner
ansible-deps: ## Installe les collections Ansible
	cd $(ANSIBLE_DIR) && ansible-galaxy collection install -r requirements.yml

ansible-ping: ## Test de connectivite
	cd $(ANSIBLE_DIR) && ansible devsecops -m ping

ansible-check: ## Simulation (dry-run)
	cd $(ANSIBLE_DIR) && ansible-playbook playbook.yml --check --diff --ask-vault-pass

ansible-run: ## Execute tout le playbook
	cd $(ANSIBLE_DIR) && ansible-playbook playbook.yml --ask-vault-pass

ansible-hardening: ## Uniquement le durcissement systeme
	cd $(ANSIBLE_DIR) && ansible-playbook playbook.yml --tags hardening --ask-vault-pass

ansible-platform: ## Uniquement la pile plateforme (Ingress, Argo CD, monitoring...)
	cd $(ANSIBLE_DIR) && ansible-playbook playbook.yml --tags platform --ask-vault-pass

ansible-runner: ## Uniquement le runner GitHub
	cd $(ANSIBLE_DIR) && ansible-playbook playbook.yml --tags runner --ask-vault-pass

## ---------- Qualite ----------
.PHONY: lint helm-lint secrets-list
lint: ## yamllint + ansible-lint + terraform fmt
	yamllint .
	cd $(ANSIBLE_DIR) && ansible-lint
	cd $(TF_DIR) && terraform fmt -check -recursive

helm-lint: ## helm lint + rendu du chart
	helm lint charts/wordpress-stack
	helm template wordpress charts/wordpress-stack --api-versions monitoring.coreos.com/v1 > /dev/null

secrets-list: ## Liste les secrets generes par Ansible (valeurs non affichees)
	@ls -l $(ANSIBLE_DIR)/.secrets/ 2>/dev/null || echo "Aucun secret genere pour le moment"
