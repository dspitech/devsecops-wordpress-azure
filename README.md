# DevSecOps WordPress : déploiement automatisé, sécurisation et observabilité sur Azure


Plateforme complète et reproductible pour héberger un site WordPress sur Microsoft Azure, avec une chaîne CI/CD qui contrôle la sécurité à chaque étape, un déploiement continu GitOps, un pare-feu applicatif et une supervision centralisée.

Tout est décrit en code : l'infrastructure (Terraform), la configuration des serveurs (Ansible), l'application (Docker et Helm), le déploiement (Argo CD) et le pipeline (GitHub Actions).

| Information | Détail |
|---|---|
| **Titre** | DevSecOps WordPress : déploiement automatisé, sécurisation et observabilité sur Azure |
| **Auteur** | LO Pape |
| **Date de publication** | 26 décembre 2026 |
| **Version** | 1.0.0 |
| **Type de document** | Portefeuille de projets techniques |
| **Environnement** | Microsoft Azure, Ubuntu Server 24.04 LTS, K3s (Kubernetes) |
| **Licence** | MIT |
---

## Table des matières

1. [Présentation](#1-présentation)
2. [Objectifs](#2-objectifs)
3. [Avantages](#3-avantages)
4. [Fonctionnalités](#4-fonctionnalités)
5. [Architecture](#5-architecture)
6. [Stack technique](#6-stack-technique)
7. [Justification des choix technologiques](#7-justification-des-choix-technologiques)
8. [Structure du dépôt](#8-structure-du-dépôt)
9. [Prérequis](#9-prérequis)
10. [Déploiement pas à pas](#10-déploiement-pas-à-pas)
11. [Configuration](#11-configuration)
12. [Pipeline CI/CD et contrôles de sécurité](#12-pipeline-cicd-et-contrôles-de-sécurité)
13. [Modèle de sécurité](#13-modèle-de-sécurité)
14. [Observabilité et détection](#14-observabilité-et-détection)
15. [Accès aux interfaces d'administration](#15-accès-aux-interfaces-dadministration)
16. [Exploitation](#16-exploitation)
17. [Dépannage](#17-dépannage)
18. [Limites connues et dette technique](#18-limites-connues-et-dette-technique)
19. [Feuille de route](#19-feuille-de-route)
20. [Contribution et licence](#20-contribution-et-licence)

---

## 1. Présentation

Ce projet fournit une plateforme DevSecOps de bout en bout autour d'un site WordPress. Une seule machine virtuelle Ubuntu Server 24.04 LTS sur Azure héberge un cluster Kubernetes léger (K3s) qui exécute l'application, ses protections et tous les outils de la chaîne.

Le flux de travail est le suivant :

1. Un développeur pousse du code sur GitHub.
2. Le pipeline GitHub Actions, exécuté sur un runner auto-hébergé, recherche des secrets, analyse le code, scanne les manifests et l'image, puis publie l'image sur GitHub Container Registry.
3. Le pipeline modifie le tag d'image dans Git. Argo CD détecte le changement et synchronise le cluster.
4. Une fois le déploiement terminé, des tests dynamiques (OWASP ZAP) et un audit spécifique WordPress (WPScan) sont lancés.
5. Les logs de l'application, du pare-feu applicatif et du système sont centralisés dans Splunk, les métriques dans Prometheus et Grafana.

## 2. Objectifs

- Automatiser intégralement la création de l'infrastructure, de la VM jusqu'à l'application, sans action manuelle sur les serveurs.
- Appliquer la sécurité dès la conception (Security by Design) et le plus tôt possible dans le cycle de développement (Shift-Left).
- Garantir qu'aucune image vulnérable ou contenant un secret n'atteigne l'environnement d'exécution.
- Disposer d'un déploiement continu piloté par Git (GitOps), traçable et réversible.
- Fournir une visibilité complète : métriques, journaux, alertes WAF et événements système.
- Servir de base pédagogique et de référence pour une démarche DevSecOps réaliste, en respectant les pratiques d'entreprise : code revu, secrets hors dépôt, versions épinglées, moindre privilège.

## 3. Avantages

| Avantage | Détail |
|---|---|
| Reproductible | Détruire et recréer tout l'environnement ne demande que quelques commandes. |
| Idempotent | Les playbooks Ansible et Terraform peuvent être relancés sans effet de bord. |
| Sécurisé par défaut | Accès restreint à une IP, SSH par clé, pare-feu, WAF, NetworkPolicies, conteneurs non-root. |
| Contrôles bloquants | Un secret, une vulnérabilité critique ou un Quality Gate en échec arrêtent le pipeline avant tout déploiement. |
| Traçable | Chaque déploiement correspond à un commit Git, chaque action système est auditée. |
| Économique | Une seule VM, configuration mémoire allégée, arrêt automatique optionnel. |
| Modulaire | Chaque brique (WAF, SIEM, SAST, supervision) peut être désactivée ou remplacée indépendamment. |

## 4. Fonctionnalités

**Infrastructure**
- Groupe de ressources, réseau virtuel, sous-réseau, IP publique statique, NSG et VM Ubuntu 24.04 LTS créés par Terraform.
- Génération automatique de la clé SSH et de l'inventaire Ansible.
- Arrêt quotidien automatique optionnel pour maîtriser les coûts.

**Système**
- Mises à jour de sécurité automatiques, synchronisation NTP, fuseau horaire.
- SSH durci (clé uniquement, algorithmes modernes, utilisateurs autorisés), fail2ban, UFW, auditd, sudo journalisé.
- Paramètres noyau (sysctl) pour Kubernetes, SonarQube et durcissement réseau, swap désactivé.

**Plateforme**
- Docker, K3s (chiffrement des secrets au repos, Traefik désactivé), Helm.
- Ingress-Nginx avec ModSecurity et OWASP Core Rule Set, journaux d'audit WAF au format JSON.
- Argo CD, SonarQube, kube-prometheus-stack, Splunk Enterprise, Fluent Bit.
- Pod Security Admission par namespace (niveau restricted pour WordPress).

**Application**
- Image WordPress durcie : utilisateur non-root, système de fichiers en lecture seule, PHP et Apache durcis, XML-RPC bloqué.
- Thème et plugin personnalisés (le plugin retire l'énumération d'utilisateurs et les informations de version).
- MariaDB en StatefulSet avec volume persistant, exportateur de métriques, NetworkPolicies en refus par défaut.

**CI/CD**
- Gitleaks, SonarQube, Trivy (Helm, Dockerfile, image), OWASP ZAP, WPScan, SBOM CycloneDX.
- Publication sur ghcr.io, mise à jour GitOps automatique, attente de l'état Synced et Healthy.

## 5. Architecture

<img width="1344" height="756" alt="image" src="https://github.com/user-attachments/assets/57d8866f-fc30-4fbe-838c-7450605eb32d" />


**Principes de flux**
- Seuls les ports 22 (votre IP), 80 et 443 (votre IP par défaut) sont ouverts sur Azure. L'API Kubernetes, Argo CD, Grafana, SonarQube et Splunk ne sont jamais exposés : l'accès se fait par tunnel SSH.
- Les secrets ne passent jamais par Git : Ansible les génère et les dépose dans des Secrets Kubernetes.
- Le cluster tire son état de Git (Argo CD). Le pipeline ne se connecte au cluster qu'avec un compte de service limité à ses besoins.

## 6. Stack technique

| Domaine | Outil | Rôle |
|---|---|---|
| Cloud | Microsoft Azure | Hébergement (VM, réseau, NSG) |
| IaC | Terraform | Provisionnement Azure |
| Configuration | Ansible | Durcissement, installation, déploiement de la plateforme |
| Conteneurs | Docker | Build des images, exécution des scanners du pipeline |
| Orchestration | K3s | Kubernetes léger mono-nœud |
| Packaging | Helm | Chart `wordpress-stack` et installation des composants |
| GitOps | Argo CD | Synchronisation continue depuis Git |
| CI | GitHub Actions (runner auto-hébergé) | Pipeline DevSecOps |
| Registre | GitHub Container Registry | Stockage des images |
| WAF | ModSecurity + OWASP CRS | Filtrage applicatif dans l'Ingress |
| Secrets | Gitleaks | Détection de secrets dans l'historique |
| SAST | SonarQube Community Build | Analyse statique du code personnalisé |
| CVE et configuration | Trivy | Image, Dockerfile, manifests Helm, Terraform |
| DAST | OWASP ZAP | Tests dynamiques passifs après déploiement |
| Audit CMS | WPScan | Coeur, plugins, thèmes, utilisateurs |
| Métriques | Prometheus, Grafana | Système, cluster, Nginx, MariaDB |
| Logs et SIEM | Fluent Bit, Splunk Enterprise | Centralisation, recherche, alertes |

## 7. Justification des choix technologiques

Cette section explique, pour chaque technologie, pourquoi elle a été retenue, quelles alternatives existaient et quels compromis le choix implique. Elle permet de défendre l'architecture devant un jury, un client ou une équipe sécurité.

### 7.1 Critères de sélection

| Critère | Signification dans ce projet |
|---|---|
| Exigence du cahier des charges | Plusieurs outils sont imposés (Azure, Terraform, Ansible, K3s, Ingress-Nginx avec ModSecurity, Argo CD, Splunk, etc.). Ils sont conservés et leurs limites sont documentées. |
| Couverture du cycle de vie | Chaque phase (code, build, déploiement, exécution, supervision) doit avoir au moins un contrôle de sécurité. |
| Reproductibilité | Tout doit pouvoir être recréé à partir du dépôt, sans action manuelle sur les serveurs. |
| Sobriété des ressources | L'ensemble tourne sur une seule VM : les outils légers sont préférés à égalité de fonction. |
| Ouverture et maturité | Préférence pour des outils open source largement adoptés, documentés et maintenus. |
| Moindre privilège | Chaque composant reçoit uniquement les droits nécessaires à sa fonction. |

### 7.2 Cloud et infrastructure

| Technologie | Rôle | Justification | Alternatives et compromis |
|---|---|---|---|
| Microsoft Azure | Hébergement de la VM, du réseau et du pare-feu réseau (NSG) | Exigence du projet. Les services IaaS utilisés (réseau virtuel, IP publique, NSG, VM) sont simples, bien intégrés à Terraform et suffisants pour un laboratoire. L'arrêt automatique de la VM aide à maîtriser les coûts. | AWS et GCP offrent des services équivalents. Les services managés (AKS, Azure Database) simplifieraient l'exploitation mais masqueraient le durcissement système et augmenteraient le coût, alors que ce projet vise justement à démontrer cette maîtrise. |
| Terraform | Création déclarative de toute l'infrastructure Azure | L'état déclaré, le plan avant application et le suivi des ressources évitent la dérive et les erreurs manuelles. Le même outil fonctionnerait sur d'autres clouds. Il génère aussi la clé SSH et l'inventaire Ansible, ce qui relie proprement les deux outils. | Bicep et ARM sont limités à Azure. Pulumi demande un langage de programmation. OpenTofu est compatible avec ce code. Limite : le fichier d'état contient la clé privée, il faut le protéger (voir section 18). |
| Ansible | Configuration et durcissement du système, installation de K3s, Helm et de la plateforme | Sans agent (simple connexion SSH), idempotent, lisible en YAML. Le même outil couvre le système d'exploitation et le déploiement des charts Helm via la collection `kubernetes.core`, ce qui garde un point d'entrée unique. | Cloud-init ne s'exécute qu'au premier démarrage et se relance mal. Puppet, Chef et Salt imposent un agent et un serveur. Des scripts shell ne sont pas idempotents. Terraform n'est pas conçu pour configurer l'intérieur d'un système. |
| Ubuntu Server 24.04 LTS | Système d'exploitation de la VM | Support à long terme (cinq ans de support standard), noyau récent, AppArmor actif par défaut, cgroup v2, compatibilité officielle avec Docker, K3s et Splunk. Image publiée par Canonical sur Azure. | Debian est très proche. Les distributions de la famille RHEL apportent SELinux mais changent les outils. Flatcar ou Talos, systèmes immuables dédiés à Kubernetes, sont plus sûrs mais s'écartent du modèle « serveur durci par Ansible » demandé. |
| Une seule VM | Support de toute la plateforme | Simplicité, coût réduit, tous les outils de la chaîne visibles au même endroit. Adapté à un laboratoire et à une démonstration. | Pas de haute disponibilité. En production, on séparerait le cluster applicatif des outils de la chaîne (SonarQube, Splunk, Argo CD). |

### 7.3 Conteneurs et orchestration

| Technologie | Rôle | Justification | Alternatives et compromis |
|---|---|---|---|
| Docker | Construction des images et exécution des scanners du pipeline (Gitleaks, Trivy, ZAP, WPScan, SonarScanner) | Permet d'exécuter chaque outil de sécurité dans une image versionnée sans l'installer sur la VM, ce qui limite la maintenance et isole les outils. Exigence du projet pour le build. | Podman, Buildah ou Kaniko construisent sans démon privilégié et seraient plus sûrs. Limite assumée : l'appartenance du runner au groupe `docker` équivaut à un accès root (voir section 13). Les charges du cluster n'utilisent pas Docker mais le containerd de K3s. |
| K3s | Cluster Kubernetes | Distribution certifiée CNCF, livrée en un seul binaire, qui consomme peu de mémoire. Elle intègre containerd, un plugin réseau, le stockage local, un équilibreur de service et l'application des NetworkPolicies. Elle propose le chiffrement des secrets au repos et des options de durcissement. Exigence du projet. | kubeadm est plus lourd à installer. MicroK8s dépend de snap. kind et minikube visent le développement. AKS est managé mais plus coûteux et cache le niveau système. |
| Helm | Chart `wordpress-stack` et installation des composants tiers | Paramétrage par valeurs, versionnement, retour arrière, et prise en charge native par Argo CD. Les composants tiers (Ingress, Prometheus, SonarQube, etc.) sont distribués sous forme de charts. | Kustomize n'a pas de logique conditionnelle (utile pour activer ou non les NetworkPolicies ou l'exportateur). Des manifests bruts ne sont pas paramétrables. |
| Argo CD | Déploiement continu GitOps | Modèle « pull » : le cluster lit l'état souhaité dans Git, donc le pipeline n'a pas besoin de droits d'écriture sur le cluster. Détection et correction automatique de la dérive (`selfHeal`), historique de déploiement dans Git, retour arrière par `git revert`, interface de suivi. | Flux CD est plus léger et sans interface, tout aussi valable. Un `helm upgrade` lancé depuis le pipeline exigerait des droits larges du pipeline sur le cluster et ne corrigerait pas les modifications manuelles. |
| Ingress-Nginx | Point d'entrée HTTP du cluster | Seul contrôleur d'entrée qui intègre nativement ModSecurity et l'OWASP Core Rule Set par simple configuration. Exigence du projet. Fournit aussi des métriques Prometheus, la limitation de débit et des journaux JSON. | Traefik, livré avec K3s, n'a pas de WAF intégré. Les WAF managés d'Azure (Application Gateway, Front Door) sont efficaces mais coûteux et hors du périmètre d'une VM unique. Limite importante : ce projet est retiré depuis mars 2026 (voir section 18). |
| NetworkPolicies et Pod Security Admission | Cloisonnement réseau et règles de sécurité des pods | Fonctions natives de Kubernetes, sans composant à ajouter. Les NetworkPolicies limitent les flux au strict nécessaire (Ingress vers WordPress, WordPress vers MariaDB). Pod Security Admission impose le profil `restricted` au namespace de l'application. | Calico ou Cilium offrent des politiques plus riches mais ajoutent un composant. Kyverno ou Gatekeeper permettent des règles personnalisées (voir section 19). |

### 7.4 Application et données

| Technologie | Rôle | Justification | Alternatives et compromis |
|---|---|---|---|
| WordPress | Application à protéger | Exigence du projet. C'est le CMS le plus répandu, donc une cible très fréquente : un cas réaliste pour illustrer les contrôles DevSecOps (plugins vulnérables, énumération d'utilisateurs, force brute). | Un site statique serait plus sûr mais ne justifierait pas la chaîne de contrôles. |
| MariaDB 11.4 | Base de données de WordPress | Compatible WordPress, open source, légère, version à support long. Déployée en StatefulSet avec volume persistant et exportateur de métriques. | MySQL est équivalent. Une base managée Azure apporterait sauvegardes et haute disponibilité mais sort du périmètre de la VM. WordPress ne fonctionne pas avec PostgreSQL. |
| Image WordPress officielle durcie, Apache et PHP 8.3 | Conteneur applicatif | L'image officielle est maintenue et suit les correctifs. Apache est conservé car il fonctionne avec le script de démarrage officiel et fournit `mod_remoteip` et `mod_headers`. Le durcissement ajoute : utilisateur non-root, système de fichiers en lecture seule, masquage des versions, XML-RPC bloqué, fonctions PHP dangereuses désactivées, code immuable (`DISALLOW_FILE_MODS`). | PHP-FPM avec Nginx demanderait deux conteneurs et plus de configuration. Une image construite de zéro serait plus petite mais plus longue à maintenir. |

### 7.5 Intégration et livraison continues

| Technologie | Rôle | Justification | Alternatives et compromis |
|---|---|---|---|
| GitHub | Hébergement du code et source de vérité GitOps | Exigence du projet. Revue par pull request, CODEOWNERS, protection de branche, historique complet analysé par Gitleaks. | GitLab ou Azure DevOps offrent des fonctions équivalentes. |
| GitHub Actions | Pipeline CI/CD | Intégration native avec le dépôt, les secrets, le registre et les permissions par job. Le workflow est un fichier versionné. | Jenkins est plus flexible mais lourd à maintenir. GitLab CI exigerait de changer de plateforme. |
| Runner auto-hébergé | Exécution des jobs sur la VM | Les contrôles doivent atteindre SonarQube, l'Ingress et Argo CD, qui ne sont volontairement pas exposés sur Internet. Un runner hébergé par GitHub devrait atteindre ces services, ce qui obligerait à les ouvrir. Le runner s'exécute avec un compte de service Kubernetes à droits minimaux. | Risque connu : il exécute du code du workflow. Compensations : dépôt privé, forks exclus, permissions minimales, kubeconfig restreint. Une alternative plus sûre consiste à utiliser des runners éphémères. |
| GitHub Container Registry (ghcr.io) | Stockage des images | Intégré à GitHub, authentification par le même jeton, lien automatique avec le dépôt, pas de ressource Azure supplémentaire. | Azure Container Registry s'intègre bien à Azure mais ajoute un service et un coût. |

### 7.6 Sécurité dans le pipeline et à l'exécution

| Technologie | Rôle | Justification | Alternatives et compromis |
|---|---|---|---|
| Gitleaks | Détection de secrets dans tout l'historique Git | Premier contrôle du pipeline, donc le plus précoce (Shift-Left). Un secret publié doit être considéré comme compromis : le détecter avant le merge est le seul moment utile. Rapide, configurable (`.gitleaks.toml`), rapports SARIF. Aussi utilisable en pre-commit local. | TruffleHog peut vérifier si un secret est encore valide mais est plus lourd. La détection native de GitHub dépend de l'offre souscrite et reste complémentaire. |
| SonarQube Community Build | Analyse statique (SAST) du thème et du plugin | Détecte des défauts de sécurité et de qualité dans le code PHP personnalisé et applique un Quality Gate bloquant. Gratuit. Exigence du projet. | Semgrep est plus léger et très bon sur PHP. PHPStan ou Psalm sont spécifiques à PHP. CodeQL ne couvre pas PHP. Limite : l'édition Community n'analyse pas séparément les branches ni les pull requests. |
| Trivy | Vulnérabilités de l'image, mauvaises configurations du Dockerfile, des manifests Helm et de Terraform, SBOM | Un seul outil couvre plusieurs contrôles (CVE du système et des bibliothèques, configuration, SBOM CycloneDX). Il s'utilise sans compte, en conteneur. L'option `--ignore-unfixed` évite de bloquer sur des failles sans correctif. | Grype et Syft couvrent les CVE et le SBOM seulement. Checkov ou tfsec ne couvrent que l'IaC. Snyk est un service commercial. |
| OWASP ZAP | Tests dynamiques (DAST) après déploiement | Référence open source, image prête à l'emploi. Le mode baseline est passif et sans risque : il peut s'exécuter automatiquement sur le site déployé. Les règles qui font échouer le pipeline sont déclarées dans `.zap/rules.tsv`. | Burp Suite Pro est commercial et orienté test manuel. Nuclei est rapide et basé sur des modèles. Le scan actif est réservé à un environnement de préproduction (voir section 19). |
| WPScan | Audit spécifique à WordPress | Les scanners génériques ignorent les versions de plugins et de thèmes WordPress. WPScan énumère le cœur, les extensions, les thèmes et les utilisateurs, et les compare à une base de vulnérabilités (jeton API gratuit). | Nuclei dispose de modèles WordPress. Wordfence et Patchstack sont des services de protection ou de veille. Limite : l'usage gratuit de WPScan est prévu pour du non commercial, à vérifier selon votre contexte. |
| ModSecurity et OWASP Core Rule Set | Pare-feu applicatif (WAF) devant WordPress | Bloque à l'exécution les attaques courantes (injection SQL, XSS, traversée de chemin) qu'aucun contrôle de build ne peut empêcher. Les règles OWASP sont éprouvées. Les journaux d'audit JSON alimentent Splunk. | Coraza est un moteur moderne compatible avec les règles CRS, activement maintenu. Un WAF managé Azure est possible mais plus coûteux. |
| Durcissement système (UFW, fail2ban, auditd, SSH, sysctl) | Protection de l'hôte | Défense en profondeur : le NSG Azure filtre au niveau cloud, UFW au niveau de la machine. fail2ban limite la force brute, auditd fournit une trace d'investigation envoyée à Splunk, le SSH par clé élimine les attaques par mot de passe. | CrowdSec ou Wazuh apportent plus de détection mais ajoutent des composants. |
| Ansible Vault | Chiffrement du jeton GitHub | Intégré à Ansible, aucune infrastructure supplémentaire. | HashiCorp Vault ou Azure Key Vault sont préférables en entreprise (voir section 19). |

### 7.7 Observabilité et détection

| Technologie | Rôle | Justification | Alternatives et compromis |
|---|---|---|---|
| Prometheus (kube-prometheus-stack) | Collecte des métriques | Standard de fait pour Kubernetes, modèle « pull » avec découverte automatique via les `ServiceMonitor`. Le chart regroupe l'opérateur, node-exporter et kube-state-metrics. Configuré pour consommer peu de mémoire (rétention de 3 jours). | Azure Monitor est managé mais payant et propriétaire. Datadog est un service commercial. VictoriaMetrics est plus économe en ressources. |
| Grafana | Tableaux de bord | Intégré au même chart, tableaux de bord Kubernetes fournis, import de tableaux Node Exporter, NGINX Ingress et MySQL. | Alternatives propriétaires moins intégrées à Prometheus. |
| Fluent Bit | Collecte et acheminement des journaux | Très léger (écrit en C), enrichit les logs avec les métadonnées Kubernetes, possède une sortie Splunk native et sait reclasser les lignes du WAF vers un index dédié. | Fluentd et Logstash consomment davantage de mémoire. Vector et OpenTelemetry Collector sont des alternatives valables. |
| Splunk Enterprise | SIEM : centralisation, recherche et alertes | Exigence du projet. Le HTTP Event Collector simplifie l'ingestion, le langage de recherche permet de corréler WAF, application et système, les alertes de détection sont fournies. Splunk est très utilisé dans les centres opérationnels de sécurité, donc pertinent pour la démonstration. | Elastic, Wazuh et Graylog sont open source mais lourds. Loki est léger mais n'est pas un SIEM. Microsoft Sentinel est le SIEM natif d'Azure. Limites : forte consommation de mémoire, licence d'évaluation puis version gratuite à volume limité. |

### 7.8 Outillage de qualité et d'exploitation

| Technologie | Justification |
|---|---|
| pre-commit | Exécute Gitleaks, `terraform fmt` et yamllint avant chaque commit, ce qui détecte les erreurs avant qu'elles atteignent le dépôt. |
| yamllint et ansible-lint | Maintiennent la cohérence et détectent les mauvaises pratiques dans le YAML et les rôles Ansible. |
| Dependabot | Propose automatiquement les mises à jour des actions GitHub, de l'image de base et des providers Terraform, ce qui réduit la dette de sécurité. |
| Makefile | Un point d'entrée unique pour les commandes courantes, utile pour l'équipe et pour documenter les gestes d'exploitation. |
| nip.io | Fournit un nom d'hôte résolvable sans acheter de domaine, pratique pour un laboratoire. À remplacer par un vrai nom de domaine en production. |

### 7.9 Matrice des risques et des contrôles

| Risque | Contrôle associé | Moment |
|---|---|---|
| Secret publié dans Git | Gitleaks, pre-commit, `.gitignore` | Commit et pipeline (étape 1) |
| Faille dans le code personnalisé | SonarQube, Quality Gate | Pipeline (étape 2a) |
| Vulnérabilité dans l'image ou ses dépendances | Trivy image, SBOM | Pipeline (étape 3) |
| Mauvaise configuration Docker ou Kubernetes | Trivy config, Pod Security Admission | Pipeline (étape 2b) et exécution |
| Attaque web (injection, XSS) en production | ModSecurity et OWASP CRS, limitation de débit | Exécution |
| Faille visible depuis l'extérieur | OWASP ZAP | Pipeline (étape 5a) |
| Plugin, thème ou cœur WordPress vulnérable, énumération d'utilisateurs | WPScan, plugin de durcissement, code immuable | Pipeline (étape 5b) et exécution |
| Accès non autorisé à la VM | NSG, UFW, SSH par clé, fail2ban | Exécution |
| Propagation dans le cluster | NetworkPolicies, RBAC restreint, profil `restricted` | Exécution |
| Modification manuelle ou dérive | Argo CD `selfHeal`, `DISALLOW_FILE_MODS` | Exécution |
| Compromission de la chaîne de build | Runner restreint, permissions minimales, forks exclus, SBOM | Pipeline |
| Incident non détecté | Splunk (alertes), Prometheus, auditd | Exécution |
| Environnement impossible à recréer | Terraform, Ansible, Helm, Git | Tout le cycle |

### 7.10 Choix à revoir pour une mise en production

Certains choix sont adaptés à un laboratoire ou imposés par le cahier des charges, mais ne seraient pas conservés tels quels en production.

| Choix actuel | Limite | Évolution recommandée |
|---|---|---|
| Ingress-Nginx | Projet retiré, plus de correctifs | Contrôleur maintenu ou Gateway API avec Coraza |
| VM unique | Aucune haute disponibilité | Séparer les outils de la chaîne du cluster applicatif, ou utiliser AKS |
| Runner auto-hébergé persistant avec accès Docker | Équivalent root sur l'hôte | Runners éphémères, build sans démon (Kaniko, Buildah) |
| Jeton personnel GitHub | Lié à un compte, durée limitée | GitHub App ou identité fédérée (OIDC) |
| Secrets stockés sur le poste d'administration | Pas de coffre central | Azure Key Vault avec External Secrets Operator |
| HTTP seul | Trafic non chiffré | cert-manager et TLS |
| SonarQube Community | Pas d'analyse par branche ni par pull request | Édition supérieure ou Semgrep en complément |
| Splunk avec licence d'évaluation | Volume limité, forte consommation | Licence adaptée ou solution plus légère selon le besoin |
| Images d'outils à étiquette mobile | Résultats non figés dans le temps | Épinglage par version ou empreinte |

---

## 8. Structure du dépôt

```text
devsecops-wordpress/
├── README.md                          Ce document
├── Makefile                           Raccourcis (terraform, ansible, lint)
├── SECURITY.md                        Politique de sécurité du dépôt
├── .gitignore                         Exclut clés, états Terraform, secrets, inventaire
├── .editorconfig                      Conventions de formatage
├── .yamllint                          Règles yamllint
├── .ansible-lint                      Règles ansible-lint
├── .pre-commit-config.yaml            Hooks locaux (gitleaks, terraform fmt, yamllint)
├── .gitleaks.toml                     Règles Gitleaks personnalisées
├── .trivyignore                       Exceptions Trivy justifiées
├── sonar-project.properties           Configuration SonarQube
├── .zap/
│   └── rules.tsv                      Règles ZAP qui font échouer le pipeline
├── .github/
│   ├── CODEOWNERS                     Relecteurs obligatoires
│   ├── dependabot.yml                 Mises à jour automatiques (actions, Docker, Terraform)
│   └── workflows/
│       └── devsecops.yml              Pipeline CI/CD avec contrôles de sécurité
├── terraform/                         Infrastructure Azure
│   ├── versions.tf                    Versions de Terraform et des providers
│   ├── variables.tf                   Variables et validations
│   ├── main.tf                        Réseau, NSG, IP publique, VM, clé SSH, inventaire Ansible
│   ├── outputs.tf                     IP publique, commande SSH
│   └── terraform.tfvars.example       Exemple de valeurs
├── ansible/                           Configuration des serveurs
│   ├── ansible.cfg
│   ├── requirements.yml               Collections Ansible
│   ├── inventory.ini.example          Exemple (le vrai est généré par Terraform)
│   ├── playbook.yml                   Playbook maître
│   ├── group_vars/all/
│   │   ├── main.yml                   Variables du projet
│   │   └── vault.yml.example          Modèle des secrets à chiffrer
│   └── roles/
│       ├── common-hardening/          Mises à jour, UFW, SSH, fail2ban, auditd, sysctl, swap
│       ├── docker-k3s/                Docker, K3s, Helm
│       ├── platform-stack/            Ingress-Nginx + ModSecurity, Argo CD, SonarQube,
│       │                              Prometheus/Grafana, Splunk, Fluent Bit, secrets applicatifs
│       └── github-runner/             Runner GitHub et compte de service à droits minimaux
├── app/
│   ├── Dockerfile                     Image WordPress durcie
│   ├── .dockerignore
│   ├── config/                        Durcissement Apache et PHP
│   └── wp-content/                    Thème et plugin personnalisés (analysés par SonarQube)
├── charts/
│   └── wordpress-stack/               Chart Helm
│       ├── Chart.yaml
│       ├── values.yaml
│       └── templates/
│           ├── _helpers.tpl
│           ├── wordpress-deployment.yaml
│           ├── wordpress-service.yaml
│           ├── wordpress-pvc.yaml
│           ├── mariadb-statefulset.yaml
│           ├── mariadb-service.yaml
│           ├── ingress-modsecurity.yaml
│           ├── network-policy.yaml
│           ├── secrets.yaml
│           ├── serviceaccount.yaml
│           ├── servicemonitor.yaml
│           └── NOTES.txt
├── gitops/
│   └── argocd-application.yaml        AppProject et Application Argo CD
├── monitoring/
│   ├── prometheus-values.yaml         kube-prometheus-stack allégé en RAM
│   └── fluent-bit-splunk.yaml         Logs Kubernetes, WAF et système vers Splunk HEC
└── scripts/
    ├── tunnel.sh                      Tunnel SSH vers les interfaces d'administration
    ├── identifiants.sh                Affiche les identifiants
    └── personnaliser.sh               Inscrit votre compte et l'adresse du site
```

## 9. Prérequis

| Machine | Rôle |
|---|---|
| **devops** (Linux ou WSL) | Poste d'administration : Git, Terraform, Ansible, ce dépôt |
| **Ordinateur avec navigateur** | Consulte les interfaces. Peut être la même machine |
| **devsecops-vm** (Azure) | Créée par Terraform |

Il faut un abonnement Azure, un compte GitHub et un compte WPScan (gratuit).

Le NSG Azure n'autorise SSH et HTTP(S) que depuis `my_ip`. Le navigateur doit donc sortir sur Internet avec la **même IP publique** que `devops`, ou être ajouté à `web_allowed_cidrs`.

| Taille de VM | Mémoire | Usage |
|---|---|---|
| `Standard_E4s_v3` (défaut) | 32 Go | Confortable |
| `Standard_D4s_v3` | 16 Go | Juste pour SonarQube et Splunk |

## 10. Déploiement pas à pas

Respectez l'ordre. Sauf mention contraire, les commandes se lancent sur **devops**.

| Étape | Action |
|---|---|
| 1 | Installer les outils |
| 2 | Préparer le projet et le dépôt GitHub |
| 3 | Créer les jetons |
| 4 | Créer l'infrastructure |
| 5 | Personnaliser et publier |
| 6 | Configurer la VM avec Ansible |
| 7 | Jeton SonarQube et secrets GitHub |
| 8 | Premier pipeline |
| 9 | Installer WordPress |
| 10 | Pipeline complet et vérifications |

### Étape 1. Installer les outils

```bash
# 1. Mettre à jour la liste des paquets disponibles sur Ubuntu
sudo apt update

# 2. Installer les outils indispensables au projet DevSecOps
# Git : gestion du code source
# GitHub CLI : interaction avec GitHub depuis le terminal
# Curl et Wget : téléchargement de fichiers
# Unzip : extraction des archives
# OpenSSH Client : connexion SSH aux machines distantes
# Pipx : installation isolée des outils Python
# GnuPG : gestion des clés et signatures cryptographiques
# Lsb-release : identification de la version Ubuntu
sudo apt install -y git gh curl wget unzip openssh-client pipx gnupg lsb-release


# 3. Installer Azure CLI
# Télécharger et exécuter le script officiel d'installation Microsoft
# Azure CLI permettra de gérer les ressources Azure depuis le terminal
curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash


# 4. Ajouter la clé GPG officielle du dépôt HashiCorp
# Cette clé permet de vérifier l'authenticité des paquets Terraform téléchargés
wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg

# 5. Ajouter le dépôt officiel HashiCorp à la liste des dépôts Ubuntu
# La version de la distribution est détectée automatiquement
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list

# 6. Actualiser la liste des paquets et installer Terraform
sudo apt update && sudo apt install -y terraform


# 7. Installer Ansible avec Pipx
# L'option --include-deps installe également les dépendances nécessaires
# Pipx isole Ansible dans son propre environnement Python
pipx install --include-deps ansible

# 8. Ajouter le répertoire des exécutables Pipx au PATH
# Cette configuration permet d'exécuter Ansible depuis le terminal
pipx ensurepath && export PATH="$HOME/.local/bin:$PATH"


# 9. Vérifier les versions des outils installés
# Azure CLI : gestion de l'infrastructure Azure
# Terraform : Infrastructure as Code (IaC)
# Ansible : automatisation et configuration des serveurs
az version; terraform version; ansible --version
```

### Étape 2. Préparer le projet et le dépôt GitHub

```bash
# 1. Cloner le dépôt GitHub contenant le projet DevSecOps WordPress sur Azure
# Cette commande télécharge le code source du projet sur la machine locale
git clone https://github.com/dspitech/devsecops-wordpress-azure.git

# 2. Accéder au répertoire du projet cloné
cd devsecops-wordpress-azure


# 3. Se connecter à son compte Microsoft Azure avec un code d'authentification
# Cette méthode permet de s'authentifier sans ouvrir directement un navigateur sur la VM
az login --use-device-code

# 4. Sélectionner l'abonnement Azure à utiliser pour le déploiement
# Remplacer <ID_ABONNEMENT> par l'identifiant réel de l'abonnement Azure
az account set --subscription "<ID_ABONNEMENT>"


# 5. Se connecter à GitHub CLI en demandant le scope workflow
# Ce scope autorise notamment la gestion des workflows GitHub Actions
gh auth login -s workflow

# 6. Configurer Git pour utiliser l'authentification GitHub CLI
# Permet d'effectuer des opérations Git authentifiées depuis le terminal
gh auth setup-git


# 7. Configurer le nom de l'utilisateur Git pour les commits
# Remplacer <VOTRE_NOM> par le nom ou pseudonyme souhaité
git config --global user.name "<VOTRE_NOM>"

# 8. Configurer l'adresse e-mail associée aux commits Git
# Remplacer <VOTRE_EMAIL> par l'adresse e-mail souhaitée
git config --global user.email "<VOTRE_EMAIL>"
```


### Étape 3. Créer les jetons

| Jeton | Où le créer | Droits | Où il sera utilisé |
|---|---|---|---|
| **GitHub PAT (classic)** | https://github.com/settings/tokens puis *Generate new token (classic)* | `repo`, `read:packages` | `vault.yml` (étape 6) |
| **WPScan API** | https://wpscan.com/register puis votre profil | gratuit, 25 requêtes par jour | secret `WPSCAN_API_TOKEN` (étape 7) |
| **SonarQube User Token** | Interface SonarQube, après l'étape 6 | type *User Token* | secret `SONAR_TOKEN` (étape 7) |

Générés automatiquement, rien à créer : mots de passe, jeton HEC Splunk, `SCAN_BYPASS_TOKEN` (dans `ansible/.secrets/`) et `GITHUB_TOKEN` du pipeline.

Azure n'utilise pas de jeton ici : `az login` suffit.

Règles : donnez une date d'expiration courte, ne collez jamais un jeton dans un chat ou un commit, révoquez-les à la fin.

### Étape 4. Créer l'infrastructure Azure (payant)

```bash
# 1. Accéder au répertoire Terraform du projet DevSecOps
cd ~/devsecops-wordpress/terraform


# 2. Récupérer l'adresse IP publique de la machine depuis laquelle on travaille
# L'option -4 force l'utilisation du protocole IPv4
# Cette IP sera utilisée pour configurer les règles d'accès réseau
curl -4 -s https://ifconfig.me; echo

# 3. Créer le fichier terraform.tfvars contenant l'adresse IP publique
# Remplacer <CETTE_IP> par l'adresse IP obtenue à l'étape précédente
# Ce fichier permet de transmettre les variables personnalisées à Terraform
echo 'my_ip = "<CETTE_IP>"' > terraform.tfvars


# 4. Initialiser Terraform
# Télécharger les providers et installer les dépendances nécessaires au projet
terraform init

# 5. Vérifier la syntaxe et la cohérence des fichiers de configuration Terraform
terraform validate

# 6. Générer un plan d'exécution Terraform et l'enregistrer dans le fichier tfplan
# Cette étape permet de visualiser les ressources qui seront créées, modifiées ou supprimées
terraform plan -out tfplan

# 7. Appliquer le plan Terraform précédemment généré
# Cette commande provisionne réellement les ressources dans Azure
terraform apply tfplan

# 8. Afficher les informations de sortie générées par Terraform
# Cette commande doit être exécutée depuis le répertoire terraform/
# Elle permet notamment de récupérer les adresses IP et autres informations utiles
terraform output
```

<img width="945" height="495" alt="image" src="https://github.com/user-attachments/assets/6f30009a-6b44-4f18-827c-f1e95e75f1c4" />


### Étape 5. Personnaliser et publier

```bash
# 1. Accéder au répertoire principal du projet DevSecOps
cd ~/devsecops-wordpress


# 2. Exécuter le script de personnalisation du projet
# Ce script permet d'adapter la configuration du projet à votre environnement
bash scripts/personnaliser.sh


# 3. Ajouter les fichiers modifiés, supprimés et nouveaux à la zone de staging Git
# L'option -A prend en compte toutes les modifications du projet
git add -A


# 4. Vérifier qu'aucun fichier sensible n'a été ajouté à l'index Git
# Recherche notamment les fichiers Terraform, les clés SSH,
# les inventaires Ansible et les fichiers contenant des secrets
# Si un fichier sensible est détecté, afficher un message STOP
git status --short | grep -E "tfstate|tfvars$|devsecops_rsa|inventory.ini$|vault.yml$|\.secrets" && echo "STOP : fichier secret indexe"


# 5. Créer un commit contenant les modifications du projet
# Le message décrit la configuration du déploiement
git commit -m "chore: configuration du deploiement"


# 6. Publier les modifications sur la branche main du dépôt GitHub
# L'option -u configure origin/main comme branche de suivi
git push -u origin main
```

Ce premier push met un pipeline en file d'attente alors que rien n'est prêt. Annulez-le :

```bash
# 1. Afficher les trois dernières exécutions des workflows GitHub Actions
# Permet de consulter leur statut : success, failure, in_progress ou cancelled
gh run list --limit 3


# 2. Annuler une exécution de workflow GitHub Actions
# Remplacer <ID> par l'identifiant réel du workflow à annuler
# Cette commande interrompt l'exécution sélectionnée
gh run cancel <ID>
```

<img width="945" height="587" alt="image" src="https://github.com/user-attachments/assets/8ea2c458-e3f4-4cc1-a72f-73b94c4ae4d0" />


### Étape 6. Configurer la VM avec Ansible

```bash
# 1. Accéder au répertoire Ansible du projet DevSecOps
cd ~/devsecops-wordpress/ansible

# 2. Installer les collections Ansible nécessaires au déploiement
# Les dépendances sont définies dans requirements.yml
ansible-galaxy collection install -r requirements.yml

# 3. Tester la connectivité avec les machines définies dans l'inventaire Ansible
ansible devsecops -m ping

# 4. Créer le fichier vault.yml à partir du modèle fourni
# Ce fichier contiendra les variables sensibles du projet
cp group_vars/all/vault.yml.example group_vars/all/vault.yml

# 5. Modifier le fichier vault.yml pour renseigner le Personal Access Token (PAT) GitHub
nano group_vars/all/vault.yml

# 6. Chiffrer le fichier vault.yml avec Ansible Vault
# Une protection par mot de passe sera demandée
ansible-vault encrypt group_vars/all/vault.yml

# 7. Lancer le playbook principal de déploiement DevSecOps
# Le mot de passe Ansible Vault sera demandé pour déchiffrer les variables sensibles
ansible-playbook playbook.yml --ask-vault-pass
```

Attendu : `failed=0`. Splunk est l'étape la plus longue. Les avertissements `PodSecurity "restricted"` et `DEPRECATION WARNING` ne sont pas bloquants.

<img width="945" height="303" alt="image" src="https://github.com/user-attachments/assets/ee9db3ac-24fc-4b33-9c2f-f21da03245db" />

<img width="945" height="234" alt="image" src="https://github.com/user-attachments/assets/00226238-509a-4c70-a4de-1b3f1a35ff28" />
<img width="945" height="288" alt="image" src="https://github.com/user-attachments/assets/19015ae0-7a1d-4932-9e00-6da66b2f0590" />
<img width="945" height="424" alt="image" src="https://github.com/user-attachments/assets/ae67281d-8ad3-4f7b-ab41-e0094b33fd03" />
<img width="945" height="182" alt="image" src="https://github.com/user-attachments/assets/4191eff2-5354-4083-ae9e-f785d4e24b20" />
<img width="945" height="400" alt="image" src="https://github.com/user-attachments/assets/a7ec5d19-4e2e-49e6-bed8-daaf80526c59" />
<img width="945" height="212" alt="image" src="https://github.com/user-attachments/assets/53dada28-3444-4868-97f4-85fae317f3f1" />


Vérification sur la VM (`terraform -chdir=../terraform output -raw ssh_command` donne la commande de connexion) :

```bash

# Afficher tous les pods Kubernetes de tous les namespaces
# Permet de vérifier l'état des applications et des composants déployés
kubectl get pods -A
```

<img width="945" height="381" alt="image" src="https://github.com/user-attachments/assets/6f4d024c-2d28-49d2-aab7-8fb3a5748bb8" />


Les pods WordPress restent en attente d'image jusqu'au premier pipeline.

### Étape 7. Jeton SonarQube et secrets GitHub

Ouvrez le tunnel SonarQube (voir [section 15](#15-accès-aux-interfaces-dadministration)) :

```bash
# 1. Exécuter le script de tunnel pour accéder à l'interface Web de SonarQube
# Le script configure un tunnel permettant d'accéder au service SonarQube
# depuis le navigateur de la machine locale
bash scripts/tunnel.sh sonarqube
```

Sur http://127.0.0.1:9000, connectez-vous avec `admin` et le mot de passe affiché par `bash scripts/identifiants.sh`. Puis : avatar > **My Account** > **Security** > **Generate Tokens** > type **User Token** > **Generate**.

<img width="945" height="454" alt="image" src="https://github.com/user-attachments/assets/6c0ab00c-f70a-4488-857f-d25bd8059fd1" />

Dans un **second terminal** :

```bash
# 1. Accéder au répertoire principal du projet DevSecOps
cd ~/devsecops-wordpress

# 2. Ajouter le token utilisateur SonarQube dans les secrets GitHub
# Coller le User Token SonarQube lorsque GitHub CLI le demande
gh secret set SONAR_TOKEN

# 3. Ajouter le token API WPScan dans les secrets GitHub
# Coller le jeton WPScan lorsque GitHub CLI le demande
gh secret set WPSCAN_API_TOKEN

# 4. Importer le token de contournement des scans depuis le fichier local
# Le contenu du fichier est transmis directement à GitHub
gh secret set SCAN_BYPASS_TOKEN < ansible/.secrets/scan_bypass_token

# 5. Créer la variable WP_HOST à partir de l'adresse IP publique fournie par Terraform
# Le nom DNS WordPress est construit automatiquement avec nip.io
gh variable set WP_HOST --body "wp.$(terraform -chdir=terraform output -raw public_ip_address).nip.io"

# 6. Afficher la liste des secrets configurés dans GitHub
# Les valeurs des secrets ne sont pas affichées
gh secret list

# 7. Afficher la liste des variables GitHub Actions configurées
gh variable list
```

Après une reconstruction, **refaites les quatre commandes** : les anciennes valeurs ne sont plus valables.

### Étape 8. Premier pipeline

```bash
# 1. Déclencher manuellement le workflow DevSecOps
# Le fichier devsecops.yml définit les étapes du pipeline CI/CD
gh workflow run devsecops.yml

# 2. Attendre 10 secondes pour laisser GitHub initialiser l'exécution
sleep 10

# 3. Suivre en temps réel l'exécution du workflow GitHub Actions
# Permet de surveiller les différentes étapes jusqu'à la fin du pipeline
gh run watch

# 4. Récupérer les dernières modifications depuis GitHub
# Rejouer les commits locaux éventuels après les modifications distantes
git pull --rebase
```

<img width="945" height="608" alt="image" src="https://github.com/user-attachments/assets/3948fe73-7835-41f8-882a-c9e2167f5eae" />

<img width="945" height="300" alt="image" src="https://github.com/user-attachments/assets/41ae2d24-e5bf-458a-8b92-726ac487c113" />
<img width="945" height="660" alt="image" src="https://github.com/user-attachments/assets/8c0d8c15-969b-403b-9538-57cc209e4690" />


Attendu : tout est vert, **ZAP et WPScan sont ignorés** avec l'avertissement « WordPress non installe ». C'est voulu : un scanner qui visite un site vierge peut remplir l'assistant et créer le compte administrateur.

### Étape 9. Installer WordPress (tout de suite)

1. Ouvrez `http://wp.<IP_VM>.nip.io`.
2. Créez le compte : pas `admin`, mot de passe long et unique.
3. **Apparence > Thèmes** : activez `DevSecOps Theme`.
4. **Extensions** : activez `DevSecOps Hardening`.
5. **Utilisateurs** : vérifiez qu'il n'existe que votre compte.

<img width="945" height="162" alt="image" src="https://github.com/user-attachments/assets/e0936d18-1b83-4388-82a1-3d7ec9272b47" />
<img width="945" height="452" alt="image" src="https://github.com/user-attachments/assets/a4f3c6e2-56d1-4f5e-944a-d300b62e0f73" />
<img width="945" height="322" alt="image" src="https://github.com/user-attachments/assets/9ab92dff-9e0a-42a7-a1d7-cbd414175299" />

### Étape 10. Pipeline complet et vérifications

```bash
# 1. Déclencher manuellement le workflow DevSecOps
# Le fichier devsecops.yml contient les étapes du pipeline CI/CD
gh workflow run devsecops.yml

# 2. Attendre 10 secondes pour laisser GitHub initialiser le workflow
sleep 10

# 3. Suivre en temps réel l'exécution du pipeline GitHub Actions
# Affiche les différentes étapes et leur état d'avancement
gh run watch

# 4. Synchroniser le dépôt local avec les dernières modifications de GitHub
# Rejoue les commits locaux au-dessus des modifications distantes
git pull --rebase
```

ZAP et WPScan s'exécutent maintenant. Sur la VM :

```bash
# 1. Vérifier l'état de synchronisation de l'application WordPress dans Argo CD
# Synced : les ressources Kubernetes correspondent à la configuration Git
# Healthy : les ressources de l'application sont considérées comme opérationnelles
kubectl -n argocd get application wordpress

# 2. Afficher les pods déployés dans le namespace WordPress
# Permet de vérifier leur état, leur disponibilité et leurs redémarrages
kubectl get pods -n wordpress
```

Un échec WPScan avec le code 5 signifie que des vulnérabilités ont été trouvées : la liste est affichée dans le journal du job.

#### Argo 

<img width="945" height="461" alt="image" src="https://github.com/user-attachments/assets/f5df1b42-d467-4131-8d6b-e8b794305792" />

<img width="945" height="466" alt="image" src="https://github.com/user-attachments/assets/7c82fbcb-fceb-43a9-b496-8336d6833505" />

<img width="945" height="314" alt="image" src="https://github.com/user-attachments/assets/ac80a4de-07a5-41d7-8708-5d7f26ba88c1" />

<img width="945" height="453" alt="image" src="https://github.com/user-attachments/assets/24040e98-748d-4255-a9c6-35e996ad650e" />


#### Splunk 

<img width="945" height="450" alt="image" src="https://github.com/user-attachments/assets/7d7424b2-81ff-49db-8cd6-2c09bec2c378" />


---

## 11. Configuration

### Valeurs à remplacer avant le premier push

| Fichier | Variable | Rôle |
|---|---|---|
| `ansible/group_vars/all/main.yml` | `github_owner`, `github_repo` | Dépôt utilisé par le runner, Argo CD et le registre |
| `gitops/argocd-application.yaml` | `repoURL` (2 occurrences) | Dépôt lu par Argo CD |
| `charts/wordpress-stack/values.yaml` | `wordpress.image.repository`, `ingress.host` | Image et nom d'hôte (l'image est ensuite mise à jour par le pipeline) |
| `app/Dockerfile` | label `org.opencontainers.image.source` | Lien du paquet ghcr.io avec le dépôt |
| `.github/CODEOWNERS`, `charts/.../Chart.yaml` | `CHANGE_ME` | Propriétaires du code |

### Variables Terraform principales

| Variable | Défaut | Description |
|---|---|---|
| `my_ip` | obligatoire | Votre IP publique, seule autorisée en SSH |
| `web_allowed_cidrs` | `[]` (vide, donc `my_ip`) | CIDR autorisés sur 80 et 443 |
| `location` | `swedencentral` | Région Azure |
| `vm_size` | `Standard_E4s_v3` | Taille de la VM |
| `os_disk_size_gb` | `128` | Taille du disque |
| `enable_auto_shutdown` | `false` | Arrêt automatique quotidien (arrête aussi K3s et le runner) |
| `shutdown_time` | `2100` | Heure d'arrêt |

### Variables Ansible principales (`group_vars/all/main.yml`)

| Variable | Description |
|---|---|
| `k3s_channel`, `k3s_version` | Canal ou version exacte de K3s |
| `*_chart_version` | Version de chaque chart Helm (vide = dernière) |
| `waf_rule_engine` | `On` (blocage) ou `DetectionOnly` (journalisation seule) |
| `waf_scan_bypass_enabled` | Autorise le pipeline DAST à passer en détection seule via un en-tête secret |
| `github_runner_enabled` | Installer ou non le runner |
| `splunk_image` | Image Splunk utilisée |
| `hardening_auto_reboot` | Redémarrage automatique après mises à jour de sécurité |

### Gestion des secrets

| Secret | Origine | Stockage |
|---|---|---|
| PAT GitHub | Vous | `ansible/group_vars/all/vault.yml` chiffré (Ansible Vault) |
| Mots de passe MariaDB, sels WordPress, mots de passe Grafana, SonarQube, Splunk, jeton HEC, jeton de contournement WAF | Générés par Ansible | `ansible/.secrets/` sur votre poste, puis Secrets Kubernetes |
| Jetons SonarQube, WPScan | Vous | Secrets GitHub Actions |

Rien de tout cela n'est versionné. Gitleaks bloque le pipeline si un secret apparaît dans l'historique.

## 12. Pipeline CI/CD et contrôles de sécurité

Fichier : `.github/workflows/devsecops.yml`. Déclencheurs : push sur `main`, pull request, lancement manuel. Chaque job s'exécute sur le runner auto-hébergé (étiquettes `self-hosted`, `linux`, `devsecops`).

| Ordre | Job | Outil | Condition d'échec |
|---|---|---|---|
| 1 | `gitleaks` | Gitleaks | Tout secret détecté dans l'historique complet |
| 2a | `sast-sonarqube` | SonarQube | Quality Gate en échec |
| 2b | `trivy-iac` | Trivy, Helm | Mauvaise configuration HIGH ou CRITICAL dans le chart rendu ou le Dockerfile ; `helm lint` en erreur |
| 3 | `build-scan-push` | Docker, Trivy | Vulnérabilité CRITICAL ou HIGH corrigeable dans l'image ; l'image n'est publiée qu'après réussite |
| 4 | `deploy-gitops` | yq, Git, kubectl | Argo CD n'atteint pas Synced et Healthy en 10 minutes |
| 5 | `wp-ready` | curl | Réponse inattendue ; si WordPress n'est pas installé, ZAP et WPScan sont ignorés |
| 5a | `dast-zap` | OWASP ZAP | Règle classée FAIL dans `.zap/rules.tsv` |
| 5b | `wpscan` | WPScan | Jeton absent, erreur de scan ou vulnérabilité détectée (code 5) |

Points de conception :
- **Pull request** : seules les étapes d'analyse et de build s'exécutent. Rien n'est publié ni déployé. Les pull requests issues de forks sont ignorées, car un runner auto-hébergé ne doit jamais exécuter du code non fiable.
- **GitOps** : le pipeline ne déploie pas directement. Il modifie `charts/wordpress-stack/values.yaml` et Argo CD applique le changement. Le commit porte `[skip ci]` pour éviter une boucle.
- **Tests dynamiques et WAF** : ZAP et WPScan envoient un en-tête secret (`X-DevSecOps-Scan`). ModSecurity passe alors en détection seule pour cette requête, ce qui laisse le scan explorer l'application tout en journalisant les alertes dans Splunk. Sans cela, le WAF bloquerait les scanners et le test n'aurait aucune valeur.
- **Traçabilité** : un SBOM CycloneDX, les rapports Gitleaks, ZAP et WPScan sont conservés comme artefacts.

Protection de branche recommandée sur `main` : pull request obligatoire, relecture par un CODEOWNER, statuts du pipeline requis. Si vous exigez la pull request pour tout push, autorisez le compte `github-actions[bot]` à contourner la règle pour le commit de mise à jour du tag.

## 13. Modèle de sécurité

### Réseau
- NSG Azure : refus par défaut, SSH uniquement depuis `my_ip`, ports 80 et 443 depuis `web_allowed_cidrs`.
- UFW sur la VM : refus entrant par défaut, SSH avec limitation de débit, ports web, réseaux des pods et des services K3s.
- Aucune interface d'administration n'est exposée ; accès par tunnel SSH.

### Système
- SSH : clé uniquement, pas de connexion root, `AllowUsers`, algorithmes modernes, bannière, journalisation détaillée. La configuration est validée avec `sshd -t` et annulée automatiquement si elle est invalide.
- fail2ban, mises à jour de sécurité automatiques, auditd (identités, sudo, SSH, K3s, Docker, commandes root, modules noyau), sudo avec pty et journal dédié.

### Kubernetes
- Secrets chiffrés au repos (`secrets-encryption`), `protect-kernel-defaults`.
- Pod Security Admission en `restricted` pour WordPress, `baseline` ou `privileged` uniquement là où un composant l'exige (node-exporter, Fluent Bit).
- NetworkPolicies : refus par défaut dans le namespace `wordpress` ; autorisés uniquement Ingress vers WordPress, WordPress vers MariaDB, Prometheus vers l'exportateur, DNS.
- Pods non-root, `readOnlyRootFilesystem`, capabilities supprimées, profil seccomp `RuntimeDefault`, pas de jeton de compte de service monté.
- Argo CD : AppProject limité au dépôt et au namespace, aucune ressource de portée cluster.

### Application
- Image non-root, aucune version exposée, XML-RPC refusé, PHP sans exécution dans les téléversements, fonctions dangereuses désactivées.
- `DISALLOW_FILE_MODS` : aucune installation de plugin depuis l'interface, le code est immuable et provient de l'image.
- WAF ModSecurity avec OWASP Core Rule Set, limitation de débit sur l'Ingress.

### Pipeline
- Runner dédié avec un kubeconfig lié à un compte de service restreint : il peut seulement lire l'application Argo CD `wordpress` et la déclencher, suivre le déploiement et ouvrir un port-forward vers SonarQube. Il ne peut lire aucun secret.
- Permissions GitHub minimales par job, concurrence maîtrisée, forks exclus.

### Points d'attention assumés
- L'appartenance du runner au groupe `docker` équivaut à un accès root sur la VM. Cela exige un dépôt privé et un contrôle strict des personnes pouvant modifier le workflow.
- Le trafic est en HTTP par défaut. Voir la feuille de route pour TLS.

## 14. Observabilité et détection

### Métriques (Prometheus et Grafana)
- Prometheus : rétention de 3 jours, limites mémoire, scrape toutes les minutes.
- Cibles : nœud (node-exporter), cluster (kube-state-metrics), Ingress-Nginx, exportateur MariaDB, Fluent Bit.
- Grafana : tableaux de bord Kubernetes fournis par la pile, plus Node Exporter Full, NGINX Ingress Controller et MySQL Overview dans le dossier DevSecOps. Les composants embarqués de K3s (etcd, scheduler, controller-manager, kube-proxy) sont exclus pour éviter de fausses alertes.

### Journaux et SIEM (Fluent Bit et Splunk)

| Index Splunk | Contenu |
|---|---|
| `k8s_logs` | Logs de tous les conteneurs (WordPress, MariaDB, Ingress, etc.) |
| `waf_logs` | Journal d'audit ModSecurity (JSON), extrait du flux de l'Ingress |
| `host_audit` | `/var/log/auth.log` et `/var/log/audit/audit.log` de la VM |

Trois alertes de détection sont préconfigurées dans l'application Splunk `devsecops` :
- pic de requêtes bloquées par le WAF (plus de 20 réponses 403 en 5 minutes) ;
- échecs d'authentification SSH (plus de 10 en 15 minutes) ;
- force brute sur `wp-login.php` (plus de 20 POST en 10 minutes).

Exemple de recherche des attaques bloquées :

```text
index=waf_logs | spath input=log path=transaction.response.http_code output=code
| spath input=log path=transaction.client_ip output=ip
| where code=403 | stats count by ip | sort - count
```

Le certificat HEC de Splunk est auto-signé : Fluent Bit n'en vérifie pas l'identité sur le réseau interne du cluster. Splunk Enterprise fonctionne avec une licence d'évaluation puis passe en version gratuite (volume quotidien limité) : vérifiez les conditions de licence applicables à votre usage.

## 15. Accès aux interfaces d'administration

WordPress est accessible directement. Les autres interfaces passent par un tunnel SSH et ne sont jamais exposées.

### 15.1 Si le navigateur est sur la machine devops

```bash
cd ~/devsecops-wordpress
bash scripts/tunnel.sh all
```

### 15.2 Si le navigateur est sur un autre ordinateur

**Sur cet ordinateur** (PowerShell ou terminal) :

```bash
ssh -t -L 8443:127.0.0.1:8443 -L 3000:127.0.0.1:3000 -L 9000:127.0.0.1:9000 -L 8000:127.0.0.1:8000 -L 9090:127.0.0.1:9090 <UTILISATEUR>@<IP_LOCALE_DEVOPS>
```

**Puis, dans cette session** (vous êtes sur devops) :

```bash
cd ~/devsecops-wordpress
bash scripts/tunnel.sh all
```

Laissez le terminal ouvert. `Ctrl+C` ferme le tunnel.

### 15.3 Adresses et identifiants

```bash
bash scripts/identifiants.sh
```

| Interface | Adresse | Utilisateur | Mot de passe |
|---|---|---|---|
| WordPress | `http://wp.<IP_VM>.nip.io/wp-admin` | le vôtre | choisi à l'installation |
| Argo CD | https://127.0.0.1:8443 | `admin` | `identifiants.sh` |
| Grafana | http://127.0.0.1:3000 | `admin` | `identifiants.sh` |
| SonarQube | http://127.0.0.1:9000 | `admin` | `identifiants.sh` (suffixe `_Aa1`) |
| Splunk | http://127.0.0.1:8000 | `admin` | `identifiants.sh` |
| Prometheus | http://127.0.0.1:9090 | aucun | aucun |

### 15.4 Que regarder dans chaque interface

- **Argo CD** : ouvrez l'application `wordpress` (état `Synced` et `Healthy`, arbre des ressources, historique). Le certificat auto-signé provoque un avertissement, attendu à travers ce tunnel.
- **SonarQube** : projet `devsecops-wordpress`, Quality Gate et onglet *Issues*.
- **Grafana** : *Dashboards*, tableaux Kubernetes et dossier DevSecOps.
- **Splunk** : *Search & Reporting*, `index=k8s_logs`, `index=waf_logs`, `index=host_audit`. Alertes dans l'application `devsecops`.
- **Prometheus** : *Status > Target health*, toutes les cibles doivent être `UP`.
- **GitHub** : onglet *Actions*, artefacts `sbom`, `gitleaks-report`, `zap-report`, `wpscan-report`.
- **Image publiée** : onglet *Packages* de votre profil.

## 16. Exploitation

### Commandes de vérification courantes

```bash
kubectl get pods -A                                   # état global
kubectl -n argocd get application wordpress           # synchronisation GitOps
kubectl -n wordpress get networkpolicy                # politiques réseau
kubectl -n ingress-nginx logs deploy/ingress-nginx-controller | tail   # accès et audit WAF
kubectl top nodes                                     # consommation
sudo ufw status verbose
sudo ausearch -k sudoers --start today                # événements d'audit
sudo fail2ban-client status sshd
```

### Mises à jour
- **Application** : modifier le code, ouvrir une pull request, fusionner. Le pipeline fait le reste.
- **Image de base WordPress** : relancer le pipeline (`workflow_dispatch`) pour reconstruire avec les derniers correctifs.
- **Composants de la plateforme** : modifier la version dans `group_vars/all/main.yml` puis `ansible-playbook playbook.yml --tags platform`. Après le premier déploiement, épinglez les charts laissés vides avec les versions de `helm list -A`.
- **Système** : mises à jour de sécurité automatiques. Les redémarrages sont à planifier si `hardening_auto_reboot` est à `false`.

### Retour arrière
Annuler le commit `ci: deploy <tag>` dans Git (`git revert`) : Argo CD resynchronise sur l'ancienne image.

### Sauvegarde de la base

```bash
kubectl -n wordpress exec statefulset/wordpress-mariadb -c mariadb -- \
  sh -c 'mariadb-dump -uroot -p"$MARIADB_ROOT_PASSWORD" --single-transaction --all-databases' \
  > backup-$(date +%F).sql
```

Les téléversements se trouvent dans le volume `wordpress-uploads`. Pour une vraie stratégie de sauvegarde, utilisez des snapshots de disque Azure ou un outil dédié (voir feuille de route).

### Rotation des secrets
Supprimer le fichier concerné dans `ansible/.secrets/` puis relancer `--tags platform`. Attention : modifier les mots de passe MariaDB sur une base déjà initialisée demande de les changer aussi dans la base (`ALTER USER`), car le volume conserve les anciens.

### Maîtrise des coûts
- Arrêt automatique : `enable_auto_shutdown = true` dans `terraform.tfvars`.
- Arrêt manuel, sans facturation de calcul : `az vm deallocate -g DevSecOps-WP-RG -n devsecops-vm` (redémarrage avec `az vm start`). Les disques et l'IP publique restent facturés.
- Consultez le calculateur de prix Azure pour votre région et votre taille de VM.

### Destruction complète

**Irréversible** : faites d'abord vos captures d'écran et sauvegardes.

```bash
cd ~/devsecops-wordpress
git pull --rebase
terraform -chdir=terraform plan -destroy
terraform -chdir=terraform destroy          # répondre yes
az resource list -o table                    # aucune ressource du projet
```

Ensuite : supprimez le runner hors ligne (*Settings > Actions > Runners* du dépôt), révoquez le PAT GitHub et le jeton WPScan. En cas d'erreur de destruction, conservez le dossier `terraform/` (état).

## 17. Dépannage

### 17.1 Erreurs rencontrées et corrigées dans cette version

| Symptôme | Cause | Correction |
|---|---|---|
| `StatefulSet "splunk": Timed out` | Utilisateur forcé et élévation interdite alors que l'image utilise `sudo`, ConfigMap en lecture seule | Manifeste Splunk revu, délai porté à 20 minutes |
| `bind: address already in use` sur 9000 | Port déjà occupé sur la VM | Ports décalés sur la VM, `ssh -t`, port propre au pipeline |
| `Warning: No outputs found` | `terraform output` lancé à la racine | `terraform -chdir=terraform output` |
| Trivy bloque sur `perl`, `util-linux`, `zlib1g` | Paquets Debian en retard dans l'image de base | `apt-get upgrade` dans le Dockerfile |
| `denied` à la publication ghcr.io | Refus ponctuel, résolu à la relance (cause exacte non établie) | Trois tentatives automatiques |
| Site intitulé « ZAP » | Le scanner a rempli l'installation de WordPress | Job `wp-ready` : aucun scan avant installation |
| WPScan code 4 | Jeton API absent | Jeton obligatoire, message explicite |
| WPScan code 5, failles du cœur | Image WordPress 6 ancienne | Image `wordpress:7-php8.3-apache` |
| `cannot pull with rebase: unstaged changes` | Modifications locales | `git status`, commit, puis `git pull --rebase` |

### 17.2 Autres diagnostics

| Symptôme | Action |
|---|---|
| Pipeline en attente | Sur la VM : `sudo systemctl status 'actions.runner.*'` |
| Job en échec | `gh run view <ID> --log-failed \| tail -60` |
| Relancer les jobs en échec | `gh run rerun <ID> --failed` |
| `denied` persistant sur ghcr.io | Paquet > *Package settings* > *Manage Actions access* : dépôt en **Write** ou **Admin** |
| Splunk non prêt | `kubectl describe pod -n splunk splunk-0` puis `kubectl logs -n splunk splunk-0 -c splunk --tail=80` |
| `ImagePullBackOff` | Image pas encore publiée, ou PAT sans `read:packages` |
| SSH refusé | Votre IP a changé : mettre à jour `my_ip`, puis `terraform apply` |
| Tunnel : port local occupé | Fermer l'ancien terminal de tunnel |

## 18. Limites connues et dette technique

**Ingress-Nginx est officiellement retiré.** Les responsables de Kubernetes (SIG Network et Security Response Committee) ont annoncé la fin de la maintenance d'Ingress-Nginx en mars 2026 : plus de version, de correctif ni de patch de sécurité. Les images et charts existants restent disponibles et fonctionnent, mais toute nouvelle vulnérabilité ne sera pas corrigée. Le projet l'utilise car c'est l'exigence du cahier des charges (WAF ModSecurity natif). Pour un usage exposé durablement sur Internet, prévoyez la migration vers un contrôleur maintenu (Gateway API, Traefik ou Envoy Gateway avec Coraza, NGINX d'éditeur avec WAF). Les NetworkPolicies, le chart et le pipeline sont indépendants du contrôleur ; seuls les fichiers `ingress-nginx-values.yaml.j2` et `ingress-modsecurity.yaml` seraient à adapter.

**Autres limites**
- La version précédente a été déployée de bout en bout. Les ajouts de cette version (`wp-ready`, nouveaux scripts, nouvelles tentatives de publication, gestion d'erreur Splunk) ont été vérifiés syntaxiquement mais pas encore exécutés sur un cluster.
- Le conteneur Splunk autorise l'élévation de privilèges et garde les capabilities par défaut (niveau Pod Security `baseline`), car l'image officielle en a besoin.
- Les versions de charts laissées vides (`kube_prometheus_stack`, `sonarqube`, `fluent_bit`) installent la dernière version disponible. Les clés de valeurs de ces charts peuvent évoluer : en cas d'erreur, comparer avec `helm show values <chart>`.
- Les images d'outils du pipeline (Gitleaks, Trivy, ZAP, WPScan, yq, SonarScanner) utilisent des étiquettes mobiles. Pour un environnement régulé, épinglez-les par version ou par empreinte.
- SonarQube Community Build n'analyse pas séparément les branches ni les pull requests : l'analyse du pipeline porte sur le code courant et ne distingue pas la branche principale.
- Une seule VM : pas de haute disponibilité. WordPress est limité à une réplique (volume en écriture unique).
- Pas de TLS par défaut : le trafic web est en HTTP. L'ouverture à Internet suppose d'ajouter TLS.
- Le state Terraform est local et contient la clé privée SSH : protégez le poste ou utilisez un backend distant chiffré (bloc commenté dans `versions.tf`).
- Les secrets générés par Ansible résident sur le poste d'administration ; en entreprise, préférez un coffre (HashiCorp Vault, Azure Key Vault avec External Secrets).
- Le tag `latest` est aussi publié par commodité, mais le déploiement utilise toujours le hash court du commit, ce qui garantit des déploiements reproductibles.

## 19. Feuille de route

- TLS automatique (cert-manager et Let's Encrypt) et redirection HTTPS.
- Migration du contrôleur d'entrée vers une solution maintenue (voir section 18).
- Gestion externe des secrets (External Secrets Operator avec Azure Key Vault).
- Sauvegardes planifiées (Velero ou snapshots Azure) et test de restauration.
- Signature des images (Cosign) et vérification à l'admission (Kyverno ou Gatekeeper).
- Backend Terraform distant et chiffré, déploiement via identité fédérée plutôt que clé locale.
- Environnement de préproduction distinct pour exécuter ZAP en mode actif.
- Alertmanager et notifications (courriel, Teams, Slack).
- Épinglage par empreinte de toutes les images et mises à jour pilotées par Renovate.

## 20. Contribution et licence

1. Créer une branche, ouvrir une pull request vers `main`.
2. Installer les hooks locaux : `pip install pre-commit && pre-commit install`.
3. Vérifier avant de proposer : `make lint` et `make helm-lint`.
4. Ne jamais committer de secret, de clé ou de fichier `terraform.tfvars`. Voir `SECURITY.md` pour signaler une vulnérabilité.

Aucune licence n'est fournie : ajoutez un fichier `LICENSE` adapté à votre contexte (par exemple MIT ou Apache 2.0) avant de partager le dépôt.
