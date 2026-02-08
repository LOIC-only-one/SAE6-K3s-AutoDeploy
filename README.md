# SAE6.DevCloud.01 - Infrastructure Cloud & CI/CD

## 📋 Description du Projet

Projet complet d'infrastructure DevCloud avec pipeline CI/CD, monitoring, chaos engineering et environnements multiples (test/preprod/prod).

### 🎯 Objectifs SAE6.DevCloud.01

✅ **Coordonner des infrastructures modulaires**  
✅ **Accompagner le développement d'applications**  
✅ **Mettre en œuvre la chaîne CI/CD complète**  
✅ **Vérifier la santé du code et monitoring**  
✅ **Planifier le déploiement avec automatisation**  
✅ **Tester la résilience (Chaos Engineering)**

### Architecture Globale

```
┌─────────────────────────────────────────────────────────────┐
│                    Proxmox (192.168.122.107)                │
│                                                               │
│  ┌────────────────┐  ┌──────────────────────────────────┐   │
│  │   GitLab VM    │  │      Cluster K3S                  │   │
│  │ 192.168.122.124│  │                                    │   │
│  │                │  │  ┌──────────────┐                 │   │
│  │ - GitLab CE    │  │  │ K3S Master   │                 │   │
│  │ - GitLab Runner│  │  │ .122.50      │                 │   │
│  │ - Docker       │  │  └──────┬───────┘                 │   │
│  │ - Registry     │  │         │                          │   │
│  │   :5000        │  │    ┌────┴────┐                    │   │
│  └────────────────┘  │    │         │                     │   │
│                      │  ┌─▼──────┐ ┌▼──────────┐         │   │
│                      │  │K3S Node│ │K3S Node   │         │   │
│                      │  │.122.227│ │.122.119   │         │   │
│                      │  └────────┘ └───────────┘         │   │
│                      └──────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────┘

Stack de monitoring & observabilité:
  - Prometheus + Grafana + Alertmanager
  - Cert-Manager (TLS automatique)
  - Chaos Mesh (tests de résilience)
  - Notifications Discord
```

## 🗂️ Structure du Projet

```
SAE6/
├── terraform/              # Infrastructure as Code
│   ├── main.tf            # Configuration des VMs Proxmox
│   ├── variables.tf       # Variables Terraform
│   ├── outputs.tf         # Sorties Terraform
│   └── terraform.tfvars.example
│
├── ansible/               # Provisioning & Configuration (TOUT via Ansible)
│   ├── inventory.ini      # Inventaire des hôtes
│   ├── site.yml          # Playbook principal
│   ├── deploy-monitoring.yml # Monitoring Prometheus/Grafana
│   ├── deploy-enhancements.yml # Cert-Manager, Chaos Mesh, Alertmanager
│   ├── DEPLOYMENT_ENHANCEMENTS.md # Documentation déploiement
│   ├── group_vars/
│   │   ├── all.yml       # Variables communes
│   │   └── secrets.yml   # Secrets (chiffré avec Ansible Vault)
│   └── roles/
│       ├── common/        # Configuration de base
│       ├── docker/        # Installation Docker
│       ├── gitlab/        # Installation GitLab
│       ├── gitlab-runner/ # Configuration GitLab Runner
│       ├── k3s-master/    # Configuration K3S Master
│       ├── k3s-client/    # Configuration K3S Workers
│       ├── monitoring/    # Stack Prometheus/Grafana
│       ├── cert-manager/  # Gestion certificats TLS
│       ├── chaos-mesh/    # Chaos Engineering
│       └── alertmanager/  # Alerting & Notifications
│
├── k8s-environments/      # Manifestes Kubernetes par environnement
│   ├── test/             # Environnement de test (1 replica)
│   ├── preprod/          # Pré-production (2 replicas + HPA)
│   └── production/       # Production (3 replicas + HPA + TLS)
│
├── gitlab-project/        # Application & Pipeline CI/CD
│   ├── .gitlab-ci.yml    # Pipeline complet:
│   │                     #  - Build Docker
│   │                     #  - Tests unitaires + couverture
│   │                     #  - Tests intégration
│   │                     #  - Scan sécurité Trivy
│   │                     #  - Deploy test/preprod/prod
│   │                     #  - Notifications Discord
│   ├── Dockerfile
│   ├── k8s/              # Manifestes K8s (legacy)
│   └── tornado-server/   # Application Python Tornado
│       ├── addrservice/  # Code source
│       ├── tests/        # Tests unitaires & intégration
│       ├── requirements.txt
│       └── requirements-dev.txt # pytest, pytest-cov, etc.
│
└── monitoring/           # Monitoring & Observabilité
    ├── k8s/             # Manifestes Prometheus/Grafana
    ├── dashboards/      # Dashboards Grafana
    │   ├── infrastructure-services.json
    │   ├── k3s-cluster-overview.json
    │   └── gitlab-runners.json  # NOUVEAU: métriques runners
    ├── k8s-extras/      # Configurations avancées
    │   ├── cert-manager-issuers.yaml
    │   ├── grafana-ingress-tls.yaml
    │   ├── alertmanager-config.yaml
    │   ├── alertmanager-deployment.yaml
    │   └── prometheus-alerts.yaml
    └── chaos-experiments/ # Expériences Chaos Engineering
        ├── README.md
        ├── pod-kill.yaml
        ├── network-delay.yaml
        ├── network-loss.yaml
        ├── cpu-stress.yaml
        ├── memory-stress.yaml
        └── scheduled-chaos.yaml
```
│       ├── k3s-client/    # Configuration K3S Clients
│       └── monitoring/    # Stack de monitoring (Prometheus + Grafana)
│
├── monitoring/            # Stack de monitoring centralisé
│   ├── k8s/              # Manifestes Kubernetes pour monitoring
│   │   ├── 00-namespace.yaml
│   │   ├── 01-prometheus-config.yaml
│   │   ├── 02-prometheus-rbac.yaml
│   │   ├── 03-prometheus-deployment.yaml
│   │   ├── 04-node-exporter.yaml
│   │   ├── 05-kube-state-metrics.yaml
│   │   ├── 06-grafana-config.yaml
│   │   └── 07-grafana-deployment.yaml
│   ├── dashboards/       # Dashboards Grafana JSON
│   │   ├── k3s-cluster-overview.json
│   │   └── infrastructure-services.json
│   └── README.md         # Documentation monitoring
│
├── k8s/                   # Manifestes Kubernetes
│   ├── namespace.yaml     # Namespace addressbook
│   ├── configmap.yaml     # Configuration de l'application
│   ├── deployment.yaml    # Déploiement de l'API
│   ├── service.yaml       # Service ClusterIP
│   ├── ingress.yaml       # Exposition externe
│   └── hpa.yaml          # Auto-scaling
│
├── .gitlab-ci.yml         # Pipeline CI/CD
├── Dockerfile            # Image Docker de l'application
├── .dockerignore         # Exclusions Docker
│
└── tutorial-python-microservice-tornado-master/
    └── [Code source de l'application]
```

## 🚀 Plan de Déploiement

### Phase 1: Provisioning Infrastructure (Terraform)

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Éditer terraform.tfvars avec vos credentials

terraform init
terraform plan
terraform apply
```

**Ressources créées:**
- GitLab VM: 8GB RAM, 2 CPU, 2 sockets
- K3S Master: 2GB RAM, 2 CPU, 2 sockets
- K3S Client 1: 4GB RAM, 2 CPU, 2 sockets
- K3S Client 2: 4GB RAM, 2 CPU, 2 sockets

### Phase 2: Configuration avec Ansible

```bash
cd ansible

# Vérifier la connectivité
ansible all -i inventory.ini -m ping

# Déployer la configuration complète
ansible-playbook -i inventory.ini site.yml

# Ou déployer par étapes
ansible-playbook -i inventory.ini site.yml --tags gitlab
ansible-playbook -i inventory.ini site.yml --tags k3s
```

**Actions effectuées:**
1. Configuration de base des VMs
2. Installation de Docker sur toutes les machines
3. Déploiement de GitLab CE + Registry
4. Installation de GitLab Runner
5. Configuration du cluster K3S (1 master + 2 clients)
6. Déploiement de la stack de monitoring (Prometheus + Grafana)

### Phase 3: Accès au Monitoring

**Grafana:**
- URL NodePort: http://192.168.122.50:30300
- URL Ingress: http://grafana.maurer.local (ajouter à /etc/hosts)
- Username: `admin`
- Password: Défini dans `ansible/group_vars/all.yml`

**Dashboards disponibles:**
- K3S Cluster Overview
- Infrastructure Services Overview

Pour plus de détails sur le monitoring, consultez [monitoring/README.md](monitoring/README.md)

### Phase 4: Configuration GitLab

1. **Accès à GitLab:**
   - URL: http://192.168.122.124
   - Récupérer le mot de passe root initial:
     ```bash
     ssh ubuntu@192.168.122.124
     sudo cat /etc/gitlab/initial_root_password
     ```

2. **Créer un nouveau projet:**
   - Nom: `addressbook-api`
   - Visibilité: Private

3. **Pousser le code:**
   ```bash
   cd tutorial-python-microservice-tornado-master
   git init
   git remote add origin http://192.168.122.124/root/addressbook-api.git
   git add .
   git commit -m "Initial commit"
   git push -u origin main
   ```

4. **Configurer GitLab Runner:**
   ```bash
   ssh ubuntu@192.168.122.124
   sudo gitlab-runner register
   # URL: http://192.168.122.124
   # Token: [depuis GitLab Settings > CI/CD > Runners]
   # Executor: docker
   # Default image: alpine:latest
   ```

5. **Configurer les variables CI/CD:**
   - Settings > CI/CD > Variables:
     - `KUBECONFIG_CONTENT`: (base64 du kubeconfig K3S)
     - `CI_REGISTRY_USER`: root
     - `CI_REGISTRY_PASSWORD`: [votre mot de passe]

### Phase 5: Configuration K3S

1. **Récupérer le kubeconfig:**
   ```bash
   ssh ubuntu@192.168.122.50
   cat ~/.kube/config
   ```

2. **Configurer l'accès à la registry GitLab depuis K3S:**
   ```bash
   kubectl create secret docker-registry gitlab-registry \
     --docker-server=192.168.122.124:5000 \
     --docker-username=root \
     --docker-password=<password> \
     -n addressbook
   ```

3. **Vérifier le cluster:**
   ```bash
   kubectl get nodes
   kubectl get pods -A
   ```

### Phase 6: Déploiement Automatique

La pipeline CI/CD se déclenche automatiquement sur chaque push:

1. **Stage Test:**
   - Tests unitaires
   - Tests d'intégration
   - Couverture de code

2. **Stage Build:**
   - Construction de l'image Docker
   - Push vers la registry GitLab

3. **Stage Deploy:**
   - Déploiement sur K3S
   - Rolling update
   - Vérification du déploiement

## 📊 Architecture Détaillée

### Composants de l'Infrastructure

#### 1. GitLab VM (192.168.122.124)
- **Rôle:** Gestion du code source et CI/CD
- **Services:**
  - GitLab CE (port 80)
  - GitLab Registry (port 5000)
  - GitLab Runner (executor Docker)
- **Ressources:** 8GB RAM, 2 vCPU

#### 2. Cluster K3S
##### Master (192.168.122.50)
- **Rôle:** Control plane du cluster
- **Composants:**
  - API Server
  - Controller Manager
  - Scheduler
  - etcd
  - Traefik Ingress Controller
  - Stack Monitoring (namespace monitoring)
    - Prometheus
    - Grafana (NodePort 30300)
    - Node Exporter (DaemonSet)
    - kube-state-metrics
- **Ressources:** 2GB RAM, 2 vCPU

##### Nodes (192.168.122.227, 192.168.122.119)
- **Rôle:** Nœuds de calcul
- **Composants:**
  - Kubelet
  - Container Runtime (containerd)
  - Pods d'application
- **Ressources:** 4GB RAM, 2 vCPU chacun

### Flux CI/CD

```
┌─────────┐     ┌────────┐     ┌─────────┐     ┌─────────┐
│Git Push │────▶│ Test   │────▶│ Build   │────▶│ Deploy  │
│         │     │ Stage  │     │ Docker  │     │ to K3S  │
└─────────┘     └────────┘     └─────────┘     └─────────┘
                    │               │                │
                    ▼               ▼                ▼
                ┌────────┐    ┌─────────┐     ┌─────────┐
                │pytest  │    │Registry │     │kubectl  │
                │coverage│    │:5000    │     │apply    │
                └────────┘    └─────────┘     └─────────┘
```

### Stratégie de Déploiement

- **Type:** Rolling Update
- **Replicas:** 3 (peut scale jusqu'à 10 avec HPA)
- **Strategy:**
  - MaxSurge: 1
  - MaxUnavailable: 1
- **Health Checks:**
  - Liveness Probe: /health endpoint
  - Readiness Probe: /health endpoint

### Haute Disponibilité

- **Load Balancing:** Traefik Ingress Controller
- **Auto-scaling:** HPA basé sur CPU (70%) et Memory (80%)
- **Self-healing:** Kubernetes restart policies
- **Distribution:** Pods répartis sur 2 nœuds workers

## 🔧 Commandes Utiles

### Terraform
```bash
# Initialiser
terraform init

# Planifier
terraform plan

# Appliquer
terraform apply

# Détruire
terraform destroy
```

### Ansible
```bash
# Test de connectivité
ansible all -idu monitoring uniquement
ansible-playbook -i inventory.ini deploy-monitoring.yml

# Déploiement  inventory.ini -m ping

# Déploiement complet
ansible-playbook -i inventory.ini site.yml

# Déploiement spécifique
ansible-playbook -i inventory.ini site.yml --limit gitlab
ansible-playbook -i inventory.ini site.yml --tags docker
```

### Kubernetes
```bash
# Vérifier les nœuds
kubectl get nodes

# Déployer l'application
kubectl apply -f k8s/

# Vérifier les déploiements
kubectl get all -n addressbook

# Logs
kubectl logs -f deployment/addressbook-api -n addressbook

# Scale manuel
kubectl scale deployment addressbook-api --replicas=5 -n addressbook

# Rollback
kubectl rollout undo deployment/addressbook-api -n addressbook

# Status du rollout
kubectl rollout status deployment/addressbook-api -n addressbook
```

### Docker
```bash
# Build local
docker build -t addressbook-api:dev .

# Run local
docker run -p 8080:8080 addressbook-api:dev

# Registry GitLab
docker login 192.168.122.124:5000
docker push 192.168.122.124:5000/addressbook-api:latest
```

## 📝 Vérifications Post-Déploiement

### 1. Vérifier GitLab
```bash
curl http://192.168.122.124
# Devrait retourner la page GitLab

# Vérifier la registry
curl http://192.168.122.124:5000/v2/
```

### 2. Vérifier K3S
```bash
kubectl cluster-info
kubectl get nodes -o wide
kubectl get pods -A
```

### 3. Vérifier l'Application
```bash
# Depuis le mastee Monitoring
```bash
# Vérifier les pods de monitoring
kubectl get pods -n monitoring

# Accéder à Grafana
curl http://192.168.122.50:30300

# Vérifier Prometheus
kubectl port-forward -n monitoring svc/prometheus 9090:9090
curl http://localhost:9090/-/healthy
```

### 5. Vérifier lr K3S
curl http://addressbook-api-service.addressbook.svc.cluster.local/health

# Via Ingress (ajouter à /etc/hosts: 192.168.122.50 addressbook.local)
curl http://addressbook.local/health
curl http://192.168.122.50/api/health
```

### 4. Vérifier la Pipeline
- GitLab > Projet > CI/CD > Pipelines
- Tous les stages doivent être verts ✓

## 🔐 Sécurité

### Bonnes Pratiques Implémentées

1. **Conteneurs:**
   - Utilisateur non-root (UID 1000)
   - Images slim (Python 3.9-slim)
   - Health checks configurés

2. **Kubernetes:**
   - Namespace isolation
   - Resource limits (CPU/Memory)
   - Network policies (à implémenter)
   - RBAC (à configurer)

3. *Monitoring:** Prometheus + Grafana
- ***Secrets:**
   - Utiliser GitLab CI/CD Variables (masked)
   - Kubernetes Secrets pour les credentials
   - Ne jamais commiter les fichiers .tfvars

## 📚 Ressources et Documentation

### Technologies Utilisées

- **Hyperviseur:** Proxmox VE
- **IaC:** Terraform 1.x
- **Configuration:** Ansible 2.x
- **Orchestration:** K3S (Kubernetes léger)
- **CI/CD:** GitLab CI
- **Conteneurs:** Docker
- **Ingress:** Traefik
- **Application:** Python 3.9 + Tornado

### Documentation Officielle

- [Terraform Proxmox Provider](https://registry.terraform.io/providers/Telmate/proxmox/latest/docs)
- [Ansible Documentation](https://docs.ansible.com/)
- [GitLab CI/CD](https://docs.gitlab.com/ee/ci/)
- [K3S Documentation](https://docs.k3s.io/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)

## 🎯 Livrables SAE6

### 1. Vidéo Démo (5 min max)
- Présentation de l'architecture
- Démonstration du pipeline CI/CD
- Déploiement automatique
- Scalabilité et haute disponibilité

### 2. Rapport Technique
- Architecture détaillée
- Choix technologiques justifiés
- Procédures de déploiement
- Problèmes rencontrés et solutions

### 3. Bilan de Compétences
- Compétences acquises
- Preuves concrètes
- Composantes essentielles validées
- Retour d'expérience

## 🐛 Troubleshooting

### Terraform ne peut pas se connecter à Proxmox
```bash
# Vérifier l'accès API
curl -k https://192.168.122.107:8006/api2/json

# Vérifier les credentials dans terraform.tfvars
```

### Ansible ne peut pas se connecter aux VMs
```bash
# Vérifier SSH
ssh ubuntu@192.168.122.124

# Vérifier l'inventaire
ansible-inventory -i inventory.ini --list
```

### GitLab Runner ne démarre pas
```bash
ssh ubuntu@192.168.122.124
sudo gitlab-runner verify
sudo gitlab-runner restart
sudo journalctl -u gitlab-runner -f
```

### Les pods K3S ne démarrent pas
```bash
kubectl describe pod <pod-name> -n addressbook
kubectl logs <pod-name> -n addressbook
kubectl get events -n addressbook --sort-by='.lastTimestamp'
```

### L'image Docker ne peut pas être pull depuis K3S
```bash
# Vérifier le secret registry
kubectl get secret gitlab-registry -n addressbook

# Recréer le secret
kubectl delete secret gitlab-registry -n addressbook
kubectl create secret docker-registry gitlab-registry \
  --docker-server=192.168.122.124:5000 \
  --docker-username=root \
  --docker-password=<password> \
  -n addressbook

# Mettre à jour le déploiement pour utiliser le secret
# Ajouter imagePullSecrets dans deployment.yaml
```

## 📞 Support

Pour toute question ou problème, consulter:
1. Les logs Terraform: `terraform.log`
2. Les logs Ansible: `-vvv` flag
3. Les logs GitLab: `/var/log/gitlab/`
4. Les logs K3S: `journalctl -u k3s`
5. Les logs Kubernetes: `kubectl logs`

---

**Auteur:** Projet SAE6 BUT3  
**Date:** Février 2026  
**Version:** 1.0
