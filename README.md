# SAE6 · K3s AutoDeploy

**Infrastructure as Code de bout en bout : Terraform crée les VM sur Proxmox, Ansible installe GitLab et un cluster K3s, puis une chaîne CI/CD teste, scanne et déploie une application Tornado sur trois environnements, avec supervision et chaos engineering.**

![Terraform](https://img.shields.io/badge/Terraform-Proxmox-7B42BC?style=flat-square&logo=terraform&logoColor=white)
![Ansible](https://img.shields.io/badge/Ansible-12%20rôles-EE0000?style=flat-square&logo=ansible&logoColor=white)
![K3s](https://img.shields.io/badge/K3s-Kubernetes-FFC61C?style=flat-square&logo=k3s&logoColor=black)
![GitLab CI](https://img.shields.io/badge/GitLab-CI%2FCD-FC6D26?style=flat-square&logo=gitlab&logoColor=white)
![Prometheus](https://img.shields.io/badge/Prometheus-Grafana-E6522C?style=flat-square&logo=prometheus&logoColor=white)
![Chaos Mesh](https://img.shields.io/badge/Chaos-Mesh-3D85C6?style=flat-square)

Projet de SAE (BUT R&T, 3ᵉ année). Une seule commande Terraform puis un playbook suffisent pour passer d'un hyperviseur vide à une plateforme complète : forge Git, registre, cluster Kubernetes, pipeline de déploiement, métriques, logs, sauvegardes et tests de résilience.

---

## Architecture

```mermaid
flowchart TB
    subgraph IAC["Poste d'administration"]
        TF[Terraform] -->|génère| INV[/inventory.ini/]
        INV --> ANS[Ansible · site.yml]
    end
    TF -->|API Proxmox| PVE
    subgraph PVE["Proxmox VE"]
        GL[gitlab-vm<br/>GitLab + Runner + Docker]
        M[k3s-master<br/>control plane]
        C1[k3s-client1]
        C2[k3s-client2]
    end
    ANS -->|SSH| GL
    ANS -->|SSH| M
    ANS -->|SSH| C1
    ANS -->|SSH| C2
    M --- C1
    M --- C2
    subgraph K8S["Cluster K3s"]
        APP[Tornado<br/>test · preprod · production]
        MON[Prometheus · Grafana<br/>Alertmanager · Loki]
        OPS[cert-manager · Velero<br/>Chaos Mesh]
    end
    M --> K8S
    GL -->|kubectl deploy| APP
```

| VM | Rôle | vCPU / RAM |
|---|---|---|
| `gitlab-vm` | GitLab, GitLab Runner, Docker | 2 / 16 Go |
| `k3s-master` | Control plane K3s, outils du cluster | 2 / 4 Go |
| `k3s-client1`, `k3s-client2` | Nœuds de travail | 2 / 2 Go |

## Pipeline CI/CD

```mermaid
flowchart LR
    B[build] --> L[lint] --> T[tests<br/>unitaires + intégration] --> S[trivy-scan<br/>sécurité]
    S --> DT[deploy-test] --> DP[deploy-preprod] --> CH[chaos-testing<br/>manuel]
    CH --> PR[deploy-production<br/>manuel]
    PR --> N[notify<br/>Discord]
```

Chaque commit sur `main` est construit, vérifié et scanné, puis déployé automatiquement en test et en préproduction. Les tests de chaos et la mise en production restent déclenchés à la main.

## Ordre de déploiement (Ansible)

```mermaid
flowchart LR
    A[common] --> B[docker] --> C[gitlab<br/>+ runner] --> D[k3s-master] --> E[k3s-client] --> F[k3s-cicd] --> G[cert-manager] --> H[chaos-mesh] --> I[monitoring<br/>+ logging] --> J[velero]
```

## Planning

![Diagramme de Gantt](DOCUMENTATIONS/DOCUMENTS/assets/gantt_maurer.png)

---

## Table des matières
- [Architecture des fichiers](#architecture-des-fichiers)
- [Prérequis](#prérequis)
- [1. Configuration des environnements et des variables](#1-configuration-des-environnements-et-des-variables)
- [2. Utilisation de Terraform](#2-utilisation-de-terraform)
- [3. Déploiement avec Ansible](#3-déploiement-avec-ansible)
- [4. Vérification du déploiement](#4-vérification-du-déploiement)
- [Notes et limitations](#notes-et-limitations)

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
### Préparation de l'hyperviseur Proxmox (avant Terraform)

Avant d'exécuter les scripts Terraform, préparez Proxmox avec :

- Stockage et réseau
  - Assurez-vous qu'un storage est disponible pour les templates (ex: `local`, `local-lvm` ou NFS/Ceph).
  - Vérifiez qu'un bridge réseau existe (généralement `vmbr0`) et qu'il a accès au réseau de gestion/VM.

- Création d'un template cloud-init Debian (recommandé)
  1. Créez une VM Debian 12 minimale depuis ISO.
  2. Installez et configurez : `qemu-guest-agent`, `cloud-init`, `ssh` et outils de base (`curl`, `wget`, `vim`).
     ```bash
     sudo apt update && sudo apt install -y qemu-guest-agent cloud-init openssh-server curl wget
     ```
  3. Configurez un utilisateur `toto` avec accès sudo et ajoutez votre clef publique SSH dans `/home/toto/.ssh/authorized_keys`.
     - Exemple d'user-data cloud-init (optionnel) :
       ```yaml
       #cloud-config
       users:
         - name: toto
           sudo: ALL=(ALL) NOPASSWD:ALL
           shell: /bin/bash
           ssh_authorized_keys:
             - ssh-ed25519 AAAA... yourkey
       package_update: true
       packages: [qemu-guest-agent]
       ```
  4. Nettoyez les identifiants et les logs pour rendre la VM clonable :
     ```bash
     sudo cloud-init clean
     sudo rm -f /etc/ssh/ssh_host_* || true
     sudo truncate -s 0 /var/log/*log || true
     ```
  5. Arrêtez la VM et convertissez-la en template via l'interface Proxmox (ou `qm template <vmid>`).
  6. Nommez le template `vm-debian-template` (ou adaptez le nom utilisé par Terraform dans `terraform/`).

- Permissions et API Token pour Terraform
  - Créez un API Token dédié pour Terraform via l'interface Proxmox : Datacenter → Permissions → API Tokens.
  - Ex: `terraform@pve!terraform` avec un rôle restreint (ou `PVEAdmin` pour tests). Notez `tokenid` et `secret`.
  - Stockez `proxmox_api_token_id` et `proxmox_api_token_secret` dans `ansible/group_vars/secrets.yml` (chiffré avec Ansible Vault).

- Réglages de sécurité et firewall
  - Assurez-vous que l'API Proxmox est accessible depuis la machine qui exécute Terraform (port 8006 HTTPS).
  - Ouvrez les ports management nécessaires entre la workstation et Proxmox.

- Tests rapides
  - Vérifiez la connexion API :
    ```bash
    # exemple avec curl (remplacez TOKENID et SECRET)
    curl -k -s "https://<proxmox-host>:8006/api2/json/version" \
      -H "Authorization: PVEAPIToken=terraform@pve!terraform=UUID-SECRET"
    ```
  - Vérifiez que le template existe et est listable dans le storage.

Ces étapes garantissent que Terraform pourra cloner des VMs depuis un template cloud-init prêt à l'emploi et provisionner le cluster sans intervention manuelle.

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

### Ansible Vault — chiffrement et utilisation

Pour protéger les secrets du projet, nous utilisons Ansible Vault. Ci-dessous les commandes et bonnes pratiques adaptées à ce dépôt.

- Créer un mot de passe Vault et le stocker localement (fichier non versionné) :

```bash
# depuis la racine du dépôt
echo 'MonVaultPassTrèsSecret' > .vault-pass
chmod 600 .vault-pass
git update-index --assume-unchanged .vault-pass
```

- Ajouter `.vault-pass` à `.gitignore` (si ce n'est pas déjà fait) :

```bash
echo ".vault-pass" >> .gitignore
```

- Chiffrer le fichier de secrets du projet :

```bash
ansible-vault encrypt ansible/group_vars/secrets.yml --vault-password-file .vault-pass
```

- Éditer le fichier chiffré de manière sécurisée :

```bash
ansible-vault edit ansible/group_vars/secrets.yml --vault-password-file .vault-pass
```

- Voir le contenu (lecture seule) :

```bash
ansible-vault view ansible/group_vars/secrets.yml --vault-password-file .vault-pass
```

- Ré-encoder avec un nouveau mot de passe (rekey) :

```bash
ansible-vault rekey ansible/group_vars/secrets.yml --new-vault-password-file .vault-pass
```

- Exécuter les playbooks avec Vault (exemple) :

```bash
# utilisation non-interactive (CI ou session locale)
ansible-playbook -i inventory.ini site.yml --vault-password-file .vault-pass

# ou en mode interactif (invite de mot de passe)
ansible-playbook -i inventory.ini site.yml --ask-vault-pass
```

- Intégration CI/CD (GitLab) :
  - Stockez le contenu du mot de passe Vault dans une variable CI/CD protégée (ex. `VAULT_PASSWORD`) et, dans le job, créez temporairement le fichier `.vault-pass` avant d'exécuter Ansible :

```yaml
script:
  - echo "$VAULT_PASSWORD" > .vault-pass
  - chmod 600 .vault-pass
  - ansible-playbook -i inventory.ini site.yml --vault-password-file .vault-pass
```

- Bonnes pratiques :
  - Ne jamais committer `.vault-pass` ni le contenu chiffré en clair.
  - Limiter l'accès au mot de passe Vault et utiliser des variables CI/CD protégées pour les pipelines.
  - Pour des environnements plus sûrs, envisagez HashiCorp Vault ou un magasin de secrets externe et l'intégration via `vault-id`.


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

---

Projet de [Loïc Maurer](https://github.com/LOIC-only-one) · Infrastructure as Code & DevOps
