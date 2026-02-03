# Architecture SAE6 - Diagrammes et Schémas

## Vue d'ensemble de l'Architecture

### Diagramme de l'Infrastructure Complète

```
                        Internet
                            │
                            │
                    ┌───────▼────────┐
                    │   Proxmox VE   │
                    │ 192.168.122.107│
                    └───────┬────────┘
                            │
            ┌───────────────┼───────────────┐
            │               │               │
    ┌───────▼────────┐     │      ┌────────▼────────┐
    │   GitLab VM    │     │      │   K3S Cluster   │
    │ .122.124       │     │      │                 │
    │                │     │      │  ┌─────────┐    │
    │ ┌────────────┐ │     │      │  │ Master  │    │
    │ │  GitLab CE │ │     │      │  │ .122.50 │    │
    │ │   Port 80  │ │     │      │  └────┬────┘    │
    │ └────────────┘ │     │      │       │         │
    │                │     │      │  ┌────┴────┐    │
    │ ┌────────────┐ │     │      │  │         │    │
    │ │  Registry  │ │◄────┼──────┼─►│         │    │
    │ │  Port 5000 │ │     │      │ ┌▼────┐ ┌─▼───┐│
    │ └────────────┘ │     │      │ │Node1│ │Node2││
    │                │     │      │ │.227 │ │.119 ││
    │ ┌────────────┐ │     │      │ └─────┘ └─────┘│
    │ │GitLab      │ │     │      │                 │
    │ │Runner      │ │     │      │ [Pods Running]  │
    │ └────────────┘ │     │      └─────────────────┘
    └────────────────┘     │
            │              │
            │              │
            └──────┬───────┘
                   │
            CI/CD Pipeline
```

## Flux de Données et Processus

### 1. Flux CI/CD Détaillé

```
Developer
    │
    │ git push
    ▼
┌──────────────────────────────────────────────────────────┐
│                    GitLab (192.168.122.124)              │
│                                                           │
│  ┌─────────────────────────────────────────────────┐    │
│  │              GitLab Repository                   │    │
│  │  - Source Code                                   │    │
│  │  - .gitlab-ci.yml                               │    │
│  └────────────────┬─────────────────────────────────┘    │
│                   │ Trigger Pipeline                     │
│                   ▼                                       │
│  ┌─────────────────────────────────────────────────┐    │
│  │           GitLab Runner (Docker)                │    │
│  │                                                  │    │
│  │  Stage 1: TEST                                  │    │
│  │  ┌──────────────────────────────────────────┐  │    │
│  │  │ • Unit Tests (pytest)                    │  │    │
│  │  │ • Integration Tests                      │  │    │
│  │  │ • Coverage Report                        │  │    │
│  │  └──────────────┬───────────────────────────┘  │    │
│  │                 │ Success                       │    │
│  │                 ▼                               │    │
│  │  Stage 2: BUILD                                │    │
│  │  ┌──────────────────────────────────────────┐  │    │
│  │  │ • docker build                           │  │    │
│  │  │ • docker tag                             │  │    │
│  │  │ • docker push to registry                │  │    │
│  │  └──────────────┬───────────────────────────┘  │    │
│  │                 │ Success                       │    │
│  │                 ▼                               │    │
│  │  Stage 3: DEPLOY                               │    │
│  │  ┌──────────────────────────────────────────┐  │    │
│  │  │ • kubectl apply manifests                │  │    │
│  │  │ • Rolling update                         │  │    │
│  │  │ • Health check verification              │  │    │
│  │  └──────────────────────────────────────────┘  │    │
│  └─────────────────────────────────────────────────┘    │
│                                                           │
│  ┌─────────────────────────────────────────────────┐    │
│  │         GitLab Container Registry               │    │
│  │         Port 5000                               │    │
│  │  • addressbook-api:latest                      │    │
│  │  • addressbook-api:SHA                         │    │
│  │  • addressbook-api:v1.x                        │    │
│  └────────────────┬─────────────────────────────────┘    │
└───────────────────┼──────────────────────────────────────┘
                    │
                    │ docker pull
                    ▼
┌──────────────────────────────────────────────────────────┐
│              K3S Cluster (192.168.122.50)                │
│                                                           │
│  ┌────────────────────────────────────────────────┐     │
│  │              Master Node (.50)                 │     │
│  │  • API Server                                  │     │
│  │  • Scheduler                                   │     │
│  │  • Controller Manager                          │     │
│  │  • etcd                                        │     │
│  └────────────┬───────────────────────────────────┘     │
│               │                                          │
│               │ Schedule Pods                            │
│               ▼                                          │
│  ┌────────────────────────┬──────────────────────────┐  │
│  │    Worker Node 1       │    Worker Node 2         │  │
│  │    (.227)              │    (.119)                │  │
│  │                        │                          │  │
│  │ ┌────────────────────┐ │ ┌──────────────────────┐│  │
│  │ │ Pod: addressbook-1 │ │ │ Pod: addressbook-2   ││  │
│  │ │ • Container        │ │ │ • Container          ││  │
│  │ │ • Port 8080        │ │ │ • Port 8080          ││  │
│  │ │ • Health: OK       │ │ │ • Health: OK         ││  │
│  │ └────────────────────┘ │ └──────────────────────┘│  │
│  │                        │                          │  │
│  │ ┌────────────────────┐ │                          │  │
│  │ │ Pod: addressbook-3 │ │                          │  │
│  │ │ • Container        │ │                          │  │
│  │ │ • Port 8080        │ │                          │  │
│  │ │ • Health: OK       │ │                          │  │
│  │ └────────────────────┘ │                          │  │
│  └────────────────────────┴──────────────────────────┘  │
│               │                                          │
│               │ Service Load Balancing                   │
│               ▼                                          │
│  ┌──────────────────────────────────────────────────┐   │
│  │      Service: addressbook-api-service            │   │
│  │      Type: ClusterIP                             │   │
│  │      Port: 80 → TargetPort: 8080                 │   │
│  └──────────────────┬───────────────────────────────┘   │
│                     │                                    │
│                     ▼                                    │
│  ┌──────────────────────────────────────────────────┐   │
│  │        Traefik Ingress Controller                │   │
│  │  • Route: /api → addressbook-service             │   │
│  │  • Route: addressbook.local → addressbook-svc    │   │
│  └──────────────────────────────────────────────────┘   │
└──────────────────────┬───────────────────────────────────┘
                       │
                       │ HTTP Request
                       ▼
                   End User
```

### 2. Architecture Kubernetes en Détail

```
Namespace: addressbook
├── ConfigMap: addressbook-config
│   ├── APP_PORT=8080
│   ├── APP_HOST=0.0.0.0
│   └── LOG_LEVEL=INFO
│
├── Deployment: addressbook-api
│   ├── Replicas: 3 (min)
│   ├── Strategy: RollingUpdate
│   │   ├── MaxSurge: 1
│   │   └── MaxUnavailable: 1
│   ├── Template:
│   │   └── Container: addressbook-api
│   │       ├── Image: 192.168.122.124:5000/addressbook-api:latest
│   │       ├── Port: 8080
│   │       ├── Resources:
│   │       │   ├── Requests: 100m CPU, 128Mi Memory
│   │       │   └── Limits: 500m CPU, 256Mi Memory
│   │       ├── LivenessProbe: /health (HTTP GET)
│   │       └── ReadinessProbe: /health (HTTP GET)
│   └── Pods:
│       ├── addressbook-api-xxxxx-1 (Node: .227)
│       ├── addressbook-api-xxxxx-2 (Node: .119)
│       └── addressbook-api-xxxxx-3 (Node: .227)
│
├── Service: addressbook-api-service
│   ├── Type: ClusterIP
│   ├── Selector: app=addressbook-api
│   ├── Port: 80
│   └── TargetPort: 8080
│
├── Ingress: addressbook-ingress
│   ├── Class: traefik
│   ├── Rules:
│   │   ├── Host: addressbook.local → Service:80
│   │   └── Path: /api → Service:80
│   └── Backend: addressbook-api-service:80
│
└── HPA: addressbook-api-hpa
    ├── Min Replicas: 2
    ├── Max Replicas: 10
    ├── Metrics:
    │   ├── CPU: 70% target
    │   └── Memory: 80% target
    └── Behavior:
        ├── ScaleDown: 50% per 60s (stabilization 300s)
        └── ScaleUp: 100% per 60s (stabilization 60s)
```

### 3. Architecture Réseau

```
┌─────────────────────────────────────────────────────────┐
│                  Network: 192.168.122.0/24              │
│                  Gateway: 192.168.122.1                 │
│                                                          │
│  ┌────────────────────────────────────────────────┐    │
│  │  .107 - Proxmox Hypervisor                     │    │
│  │  • Management Interface                        │    │
│  │  • Web UI :8006                                │    │
│  │  • API Endpoint                                │    │
│  └────────────────────────────────────────────────┘    │
│                                                          │
│  ┌────────────────────────────────────────────────┐    │
│  │  .124 - GitLab VM                              │    │
│  │  Ports:                                        │    │
│  │    • 22   - SSH                                │    │
│  │    • 80   - GitLab Web UI                      │    │
│  │    • 443  - HTTPS (optional)                   │    │
│  │    • 5000 - Docker Registry                    │    │
│  └────────────────────────────────────────────────┘    │
│                                                          │
│  ┌────────────────────────────────────────────────┐    │
│  │  .50 - K3S Master                              │    │
│  │  Ports:                                        │    │
│  │    • 22    - SSH                               │    │
│  │    • 6443  - Kubernetes API                    │    │
│  │    • 80    - Traefik HTTP                      │    │
│  │    • 443   - Traefik HTTPS                     │    │
│  │    • 10250 - Kubelet API                       │    │
│  └────────────────────────────────────────────────┘    │
│                                                          │
│  ┌────────────────────────────────────────────────┐    │
│  │  .227 - K3S Worker Node 1                      │    │
│  │  Ports:                                        │    │
│  │    • 22    - SSH                               │    │
│  │    • 10250 - Kubelet API                       │    │
│  └────────────────────────────────────────────────┘    │
│                                                          │
│  ┌────────────────────────────────────────────────┐    │
│  │  .119 - K3S Worker Node 2                      │    │
│  │  Ports:                                        │    │
│  │    • 22    - SSH                               │    │
│  │    • 10250 - Kubelet API                       │    │
│  └────────────────────────────────────────────────┘    │
└──────────────────────────────────────────────────────────┘

Internal K3S Network (Overlay):
┌─────────────────────────────────────────────────────────┐
│  Cluster Network: 10.42.0.0/16 (Pods)                   │
│  Service Network: 10.43.0.0/16 (Services)               │
│  CNI: Flannel (VXLAN)                                   │
└──────────────────────────────────────────────────────────┘
```

### 4. Séquence de Déploiement Complet

```
Phase 1: Infrastructure Provisioning
─────────────────────────────────────
Admin → Terraform
  │
  ├─> terraform init
  ├─> terraform plan
  └─> terraform apply
       │
       └─> Proxmox API
            │
            ├─> Create VM: gitlab-vm
            ├─> Create VM: k3s-master
            ├─> Create VM: k3s-client1
            └─> Create VM: k3s-client2

Phase 2: Configuration Management
──────────────────────────────────
Admin → Ansible
  │
  └─> ansible-playbook site.yml
       │
       ├─> Configure: gitlab-vm
       │    ├─> Role: common
       │    ├─> Role: docker
       │    ├─> Role: gitlab
       │    └─> Role: gitlab-runner
       │
       ├─> Configure: k3s-master
       │    ├─> Role: common
       │    ├─> Role: docker
       │    └─> Role: k3s-master
       │         └─> Generate K3S token
       │
       └─> Configure: k3s-clients
            ├─> Role: common
            ├─> Role: docker
            └─> Role: k3s-client
                 └─> Join cluster with token

Phase 3: Application Setup
───────────────────────────
Developer → Git
  │
  ├─> git push origin main
  │
  └─> GitLab
       │
       └─> Trigger CI/CD Pipeline
            │
            ├─> Job: test:unit
            │    └─> pytest → Success
            │
            ├─> Job: test:integration
            │    └─> pytest → Success
            │
            ├─> Job: build:docker
            │    ├─> docker build
            │    └─> docker push → Registry
            │
            └─> Job: deploy:k3s
                 ├─> kubectl apply namespace
                 ├─> kubectl apply configmap
                 ├─> kubectl apply deployment
                 ├─> kubectl apply service
                 ├─> kubectl apply ingress
                 └─> kubectl rollout status
                      │
                      └─> Application Running!

Phase 4: Monitoring & Verification
───────────────────────────────────
Admin → kubectl
  │
  ├─> kubectl get nodes
  ├─> kubectl get pods -n addressbook
  ├─> kubectl get svc -n addressbook
  └─> curl http://192.168.122.50/api/health
       │
       └─> HTTP 200 OK ✓
```

### 5. High Availability & Scaling Strategy

```
Normal Load (3 Replicas)
─────────────────────────
    ┌──────┐  ┌──────┐  ┌──────┐
    │Pod 1 │  │Pod 2 │  │Pod 3 │
    └──┬───┘  └──┬───┘  └──┬───┘
       │         │         │
       └─────────┼─────────┘
                 │
          ┌──────▼──────┐
          │   Service   │
          │ Load Balance│
          └─────────────┘

High Load Detected (CPU > 70%)
───────────────────────────────
HPA Decision: Scale UP
       │
       ▼
    ┌──────┐  ┌──────┐  ┌──────┐  ┌──────┐  ┌──────┐
    │Pod 1 │  │Pod 2 │  │Pod 3 │  │Pod 4 │  │Pod 5 │
    └──┬───┘  └──┬───┘  └──┬───┘  └──┬───┘  └──┬───┘
       │         │         │         │         │
       └─────────┼─────────┼─────────┼─────────┘
                 │         │         │
          ┌──────▼─────────▼─────────▼──┐
          │       Service                │
          │    Load Balance (5 pods)     │
          └──────────────────────────────┘

Low Load (CPU < 50%)
────────────────────
HPA Decision: Scale DOWN (gradual)
       │
       ▼
    ┌──────┐  ┌──────┐  ┌──────┐
    │Pod 1 │  │Pod 2 │  │Pod 3 │  (Pods 4,5 terminated)
    └──┬───┘  └──┬───┘  └──┬───┘
       │         │         │
       └─────────┼─────────┘
                 │
          ┌──────▼──────┐
          │   Service   │
          └─────────────┘
```

## Matrices de Ressources

### Allocation CPU/RAM par VM

| VM             | vCPU | Sockets | RAM  | Disk | Usage Principal        |
|----------------|------|---------|------|------|------------------------|
| gitlab-vm      | 2    | 2       | 8GB  | 50GB | GitLab + Registry      |
| k3s-master     | 2    | 2       | 2GB  | 30GB | Control Plane          |
| k3s-client1    | 2    | 2       | 4GB  | 30GB | Worker Pods            |
| k3s-client2    | 2    | 2       | 4GB  | 30GB | Worker Pods            |
| **TOTAL**      | **8**| **8**   |**18GB**|**140GB**| -               |

### Allocation Kubernetes Resources

| Component          | Requests CPU | Limits CPU | Requests RAM | Limits RAM |
|--------------------|--------------|------------|--------------|------------|
| addressbook-api    | 100m         | 500m       | 128Mi        | 256Mi      |
| × 3 replicas       | 300m         | 1500m      | 384Mi        | 768Mi      |
| System (K3S)       | ~500m        | -          | ~500Mi       | -          |
| **Available Workers** | 4000m    | -          | 8192Mi       | -          |
| **Buffer**         | 3200m (80%)  | -          | 7308Mi (89%) | -          |

## Checklist de Validation

### ✅ Infrastructure
- [ ] Proxmox accessible (https://192.168.122.107:8006)
- [ ] 4 VMs créées et démarrées
- [ ] Connectivité réseau entre toutes les VMs
- [ ] SSH fonctionnel sur toutes les VMs

### ✅ GitLab
- [ ] GitLab Web UI accessible (http://192.168.122.124)
- [ ] Repository créé et code poussé
- [ ] GitLab Runner enregistré et actif
- [ ] Registry Docker fonctionnelle (:5000)
- [ ] Pipeline .gitlab-ci.yml détectée

### ✅ K3S Cluster
- [ ] Master node opérationnel
- [ ] 2 worker nodes joints au cluster
- [ ] kubectl fonctionnel depuis master
- [ ] Traefik Ingress Controller actif
- [ ] CoreDNS résolution fonctionnelle

### ✅ Application
- [ ] Namespace `addressbook` créé
- [ ] Deployment avec 3 replicas running
- [ ] Service ClusterIP accessible
- [ ] Ingress configuré
- [ ] Health checks OK
- [ ] Logs applicatifs clean

### ✅ CI/CD
- [ ] Tests unitaires passent
- [ ] Image Docker build réussie
- [ ] Image pushée dans la registry
- [ ] Déploiement K3S automatique
- [ ] Rolling update fonctionnel
- [ ] Pipeline complète verte ✓

---

**Maintenance et Updates:**
- Documenter tous les changements d'architecture
- Maintenir les diagrammes à jour
- Versionner les configurations
