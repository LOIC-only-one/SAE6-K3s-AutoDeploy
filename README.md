# SAE6 - Infrastructure as Code pour Application Tornado

## Table des matières
- [Vue d'ensemble](#vue-densemble)
- [Architecture des fichiers](#architecture-des-fichiers)
- [Prérequis](#prérequis)
- [1. Configuration des environnements et des variables](#1-configuration-des-environnements-et-des-variables)
- [2. Utilisation de Terraform](#2-utilisation-de-terraform)
- [3. Déploiement avec Ansible](#3-déploiement-avec-ansible)
- [4. Vérification du déploiement](#4-vérification-du-déploiement)
- [Notes et limitations](#notes-et-limitations)

![Gantt Chart](DOCUMENTATIONS/DOCUMENTS/assets/gantt_maurer.png)

## Vue d'ensemble

Cette documentation guide l'installation et la mise en place d'une infrastructure as code pour une application Tornado utilisant Terraform et Ansible. Le projet déploie automatiquement un cluster K3s avec GitLab, monitoring (Prometheus/Grafana), et l'application dans trois environnements (test, préprod, production).

## Architecture des fichiers

Le projet est organisé selon la structure suivante :

- **ansible/** : Playbooks Ansible pour la configuration automatisée
  - `ansible.cfg` : Configuration globale Ansible
  - `inventory.ini` : Liste des hôtes cibles (auto-généré par Terraform)
  - `site.yml` : Playbook principal orchestrant le déploiement
  - `group_vars/` : Variables de configuration
    - `all.yml` : Variables communes à tous les hôtes
    - `secrets.yml` : Secrets sensibles (chiffrés avec ansible-vault)
  - `roles/` : Rôles réutilisables pour chaque composant système

- **terraform/** : Définition de l'infrastructure as code
  - `main.tf` : Configuration principale des ressources Proxmox
  - `variables.tf` : Définition des variables d'entrée
  - `outputs.tf` : Valeurs de sortie (adresses IP, etc.)
  - `terraform.tfvars` : Valeurs concrètes des variables
  - `tfplan` : Plan d'exécution généré (fichier binaire)

- **gitlab-project/** : Application source et CI/CD
  - `Dockerfile` : Construction de l'image conteneurisée
  - `tornado-server/` : Code source de l'application Python
  - `k8s-environments/` : Manifestes de déploiement Kubernetes

- **k8s-environments/** : Configurations Kubernetes par environnement
  - `preprod/`, `production/`, `test/` : Déploiements, services, ingress

- **monitoring/** : Stack de surveillance
  - `k8s/` : Déploiements Prometheus, Grafana, Loki
  - `dashboards/` : Tableaux de bord pré-configurés
  - `chaos-experiments/` : Tests de chaos engineering

- **DOCUMENTATIONS/** : Ressources documentaires
  - `DEMONSTRATION/` : Guides pratiques par fonctionnalité
  - `DOCUMENTS/` : Rapports et assets du projet

## Prérequis

### Sur la machine hôte
- **Terraform** (>= 1.0) : `apt install terraform` ou téléchargement depuis [terraform.io](https://terraform.io)
- **Ansible** (>= 2.9) : `apt install ansible`
- **SSH client** : Configuré pour l'accès aux VMs
- **Git** : Pour le versioning

### Sur Proxmox
- **Template de base** : Un template VM Debian (nom : `debian-template-vm`) avec :
  - Debian 11/12 installé
  - SSH activé et configuré
  - Utilisateur `toto` avec sudo
  - Outils de base installés (curl, wget, etc.)
  - Clonable pour créer les VMs du cluster

### Autorisations Proxmox
- **Token API** avec permissions : `pve-admin`, `administrateur`, `pve-vm`
- **Utilisateur PVE** associé au token (optionnel)

## 1. Configuration des environnements et des variables

Les variables de configuration sont centralisées dans `ansible/group_vars/`.

### Variables communes (`all.yml`)

```yaml
---
# Variables communes pour tous les hôtes
# Les secrets sensibles sont maintenant dans secrets.yml (chiffré avec ansible-vault)

# Version du déploiement
version: "1.0.0"

# Configuration GitLab
gitlab_domain: "gitlab.maurer.local"
gitlab_project_name: "tornado-server"
gitlab_project_description: "Application Tornado Server - SAE6 BUT3"
gitlab_project_visibility: "private"

# Configuration réseau
k3s_cluster_domain: "k3s.local"

# Environnements de déploiement
environments:
  - name: test
    namespace: addressbook-test
    replicas: 1
    domain: "tornado-test.k3s.local"
  - name: preprod
    namespace: addressbook-preprod
    replicas: 2
    domain: "tornado-preprod.k3s.local"
  - name: production
    namespace: addressbook
    replicas: 3
    domain: "tornado.k3s.local"
```

### Secrets sensibles (`secrets.yml`)

Copiez le fichier exemple et personnalisez-le :

```bash
cp ansible/group_vars/secrets.yml.example ansible/group_vars/secrets.yml
```

Contenu type :

```yaml
---
# Secrets - À chiffrer avec ansible-vault edit secrets.yml

# Identifiants GitLab
gitlab_root_password: "MotDePasseComplexe123!"
gitlab_api_token: "glpat-xxxxxxxxxxxxxxxx"
gitlab_registry_password: "MotDePasseComplexe123!"

# Version du déploiement
version: "1.0.0"

# Identifiants Grafana
grafana_admin_password: "GrafanaSecurePass456!"

# Token Proxmox
proxmox_api_token_id: "terraform@pve!terraform"
proxmox_api_token_secret: "uuid-du-token"

# Base de données (si utilisée)
db_password: "DBSecurePass789!"

# Notifications Discord
discord_webhook_url: "https://discord.com/api/webhooks/.../..."

# Token GitLab Runner
gitlab_runner_token: "GRxxxxxxxxxx"
```

> **Sécurité** : Utilisez `ansible-vault encrypt secrets.yml` pour chiffrer ce fichier.

## 2. Utilisation de Terraform

### Initialisation
```bash
cd terraform
terraform init
```

### Validation
```bash
terraform validate
```

### Planification
```bash
terraform plan -out=tfplan
```

### Déploiement
```bash
terraform apply tfplan
```

Terraform créera les VMs sur Proxmox et générera `ansible/inventory.ini`.

## 3. Déploiement avec Ansible

Ansible configure automatiquement les serveurs selon deux phases :

### Phase 1 : Configuration locale
Ajout des entrées DNS dans `/etc/hosts` de la machine hôte.

### Phase 2 : Configuration distante
Déploiement et configuration des services sur les VMs :
- Installation Docker, K3s
- Configuration GitLab, monitoring
- Déploiement de l'application

Exécution :
```bash
cd ansible
ansible-playbook site.yml
```

**Note** : Ansible nécessite un accès root et demandera le mot de passe utilisateur.

## 4. Vérification du déploiement

Accédez aux services déployés :
- **GitLab** : http://gitlab.maurer.local
- **Grafana** : https://grafana.k3s.local
- **Application** : http://tornado.k3s.local (production)

## Notes et limitations

- SSL/TLS non implémenté pour GitLab (HTTP uniquement)
- Monitoring complet avec Prometheus/Grafana
- Support chaos engineering intégré
- CI/CD via GitLab avec runners auto-hébergés

Pour plus de détails, consultez `DOCUMENTATIONS/DEMONSTRATION/`.