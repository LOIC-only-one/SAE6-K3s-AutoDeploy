# Rapport Technique - SAE6 : Infrastructure as Code et DevOps

## 1. Résumé et Objectifs

Ce projet déploie automatiquement une application cloud-native (Tornado AddressBook) sur un cluster Kubernetes (K3s) en utilisant des pratiques DevOps modernes. Les objectifs incluent l'automatisation complète via IaC (Terraform), la configuration (Ansible), les pipelines CI/CD (GitLab), l'observabilité (Prometheus/Grafana), la sauvegarde (Velero) et la validation de résilience via chaos engineering.

**Objectifs pédagogiques** : Maîtriser les outils DevOps, démontrer des compétences en architecture cloud-native et gestion de projet agile.

[Insert image: Diagramme d'architecture générale du projet]

---

## 2. Architecture Générale

### Infrastructure Provisionnée
- **3 environnements** : Test, Préprod, Production avec namespaces dédiés
- **Cluster K3s** : 1 master + 2 workers + 1 nœud CI/CD
- **Services déployés** : Application, GitLab, Monitoring, Backup, Chaos Engineering

[Insert image: Schéma réseau et composants]

### Décisions Architecturales
- **Terraform** : Provisioning des VMs sur Proxmox pour reproductibilité
- **Ansible** : Configuration post-déploiement avec rôles modulaires
- **GitLab CI/CD** : Pipelines multi-stages avec promotion manuelle
- **Kubernetes** : Orchestration avec manifests paramétrés par environnement

---

## 3. Terraform - Infrastructure as Code

### Configuration Principale
```hcl
# terraform/main.tf - Extrait
terraform {
  required_providers {
    proxmox = {
      source  = "telmate/proxmox"
      version = "3.0.2-rc04"
    }
  }
}

provider "proxmox" {
  pm_api_url          = var.proxmox_api_url
  pm_tls_insecure     = true
  pm_api_token_id     = var.proxmox_api_token_id
  pm_api_token_secret = var.proxmox_api_token_secret
}

resource "proxmox_vm_qemu" "k3s-master" {
  name        = "k3s-master"
  target_node = var.proxmox_node
  clone       = "debian-template-vm"
  # ... configuration VM
}
```

[Insert image: Sortie terraform plan]

### Variables et Outputs
```hcl
# terraform/variables.tf - Extrait
variable "proxmox_api_url" {
  description = "URL de l'API Proxmox"
  type        = string
}

# terraform/outputs.tf - Extrait
output "k3s_master_ip" {
  value = proxmox_vm_qemu.k3s-master.default_ipv4_address
}
```

[Insert image: Interface Proxmox avec VMs créées]

---

## 4. Ansible - Automatisation de Configuration

### Structure Modulaire
```
ansible/
├── site.yml                 # Playbook principal
├── inventory.ini           # Inventaire généré par Terraform
├── group_vars/
│   ├── all.yml            # Variables communes
│   └── secrets.yml        # Secrets chiffrés
└── roles/
    ├── k3s-master/        # Configuration master K3s
    ├── gitlab/           # Déploiement GitLab
    ├── monitoring/       # Stack Prometheus/Grafana
    └── velero/           # Sauvegarde
```

### Playbook Principal
```yaml
# ansible/site.yml - Extrait
---
- name: Configure GitLab server
  hosts: gitlab
  roles:
    - common
    - docker
    - gitlab

- name: Configure K3s cluster
  hosts: k3s_master
  roles:
    - k3s-master
```

[Insert image: Arborescence des rôles Ansible]

### Rôle K3s Master
```yaml
# ansible/roles/k3s-master/tasks/main.yml - Extrait
---
- name: Install K3s
  shell: curl -sfL https://get.k3s.io | sh -
  
- name: Get K3s token
  shell: cat /var/lib/rancher/k3s/server/node-token
  register: k3s_token
```

[Insert image: Exécution Ansible en cours]

---

## 5. GitLab CI/CD - Pipelines Automatisées

### Pipeline Multi-Stages
```yaml
# gitlab-project/.gitlab-ci.yml - Extrait
stages:
  - build
  - lint
  - test
  - security
  - deploy-test
  - deploy-preprod
  - chaos
  - deploy-prod
  - notify

build:
  stage: build
  script:
    - docker build -t $IMAGE_TAG .
    - docker push $IMAGE_TAG

deploy-test:
  stage: deploy-test
  script:
    - kubectl apply -f k8s-environments/test/
```

[Insert image: Pipeline GitLab en cours d'exécution]

### Jobs de Qualité
```yaml
# Job de linting Kubernetes
lint:
  stage: lint
  script:
    - find k8s-environments/ -name "*.yaml" | xargs kube-linter lint
    - find k8s-environments/ -name "*.yaml" | xargs kube-score score
```

[Insert image: Rapports de linting dans artifacts]

---

## 6. Kubernetes - Déploiements et Services

### Manifests Applicatifs
```yaml
# k8s-environments/preprod/deployment.yaml - Extrait
apiVersion: apps/v1
kind: Deployment
metadata:
  name: addressbook-api
  namespace: addressbook-preprod
spec:
  replicas: 2
  selector:
    matchLabels:
      app: addressbook
  template:
    spec:
      containers:
      - name: addressbook
        image: registry.gitlab.maurer.local/root/tornado-server:latest
        ports:
        - containerPort: 8080
        resources:
          requests:
            memory: "128Mi"
            cpu: "100m"
          limits:
            memory: "512Mi"
            cpu: "500m"
```

[Insert image: Déploiement dans Kubernetes Dashboard]

### Ingress et Services
```yaml
# k8s-environments/preprod/ingress.yaml - Extrait
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: addressbook-ingress
  namespace: addressbook-preprod
  annotations:
    cert-manager.io/cluster-issuer: "letsencrypt-prod"
spec:
  tls:
  - hosts:
    - tornado-preprod.k3s.local
    secretName: addressbook-tls
  rules:
  - host: tornado-preprod.k3s.local
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: addressbook-service
            port:
              number: 8080
```

[Insert image: Interface Grafana avec métriques]

---

## 7. Monitoring et Observabilité

### Stack Prometheus/Grafana
```yaml
# monitoring/k8s/prometheus-deployment.yaml - Extrait
apiVersion: apps/v1
kind: Deployment
metadata:
  name: prometheus
  namespace: monitoring
spec:
  replicas: 1
  template:
    spec:
      containers:
      - name: prometheus
        image: prom/prometheus:latest
        ports:
        - containerPort: 9090
```

[Insert image: Dashboard Grafana - Métriques cluster]

### Alerting avec Alertmanager
```yaml
# monitoring/k8s/alertmanager-config.yaml - Extrait
apiVersion: v1
kind: ConfigMap
metadata:
  name: alertmanager-config
  namespace: monitoring
data:
  config.yml: |
    global:
      smtp_smarthost: 'smtp.example.com:587'
    route:
      receiver: 'discord'
    receivers:
    - name: 'discord'
      webhook_configs:
      - url: 'https://discord.com/api/webhooks/.../'
```

[Insert image: Notification Discord d'alerte]

---

## 8. Sauvegarde et Restauration (Velero)

### Configuration Velero
```yaml
# ansible/roles/velero/tasks/main.yml - Extrait
---
- name: Install Velero
  shell: |
    velero install \
      --provider aws \
      --plugins velero/velero-plugin-for-aws:v1.8.1 \
      --bucket velero-backups \
      --secret-file /tmp/credentials \
      --backup-location-config region=minio,s3ForcePathStyle=true,s3Url=http://minio.minio-system.svc.cluster.local:9000
```

[Insert image: Liste des sauvegardes Velero]

### Simulation de Restauration
```bash
# Commandes de démonstration
velero backup create backup-addressbook-preprod --include-namespaces addressbook-preprod
velero restore create --from-backup backup-addressbook-preprod
```

[Insert image: Restauration en cours]

---

## 9. Chaos Engineering

### Expériences Chaos Mesh
```yaml
# monitoring/chaos-experiments/pod-kill.yaml - Extrait
apiVersion: chaos-mesh.org/v1alpha1
kind: PodChaos
metadata:
  name: pod-kill-chaos
  namespace: addressbook-preprod
spec:
  action: pod-kill
  mode: one
  selector:
    namespaces:
      - addressbook-preprod
    labelSelectors:
      app: addressbook
  scheduler:
    cron: "@every 5m"
```

[Insert image: Expérience chaos en cours - Pod killed]

[Insert image: Récupération automatique - HPA scaling]

---

## 10. Sécurité et Gestion des Secrets

### Chiffrement Ansible Vault
```bash
# Chiffrement des secrets
ansible-vault encrypt ansible/group_vars/secrets.yml

# Utilisation dans playbooks
- name: Deploy with secrets
  template:
    src: config.j2
    dest: /etc/config
  vars:
    db_password: "{{ db_password }}"
```

[Insert image: Fichier secrets.yml chiffré]

### TLS et Certificats
```yaml
# ansible/roles/cert-manager/templates/cert-issuer.yaml.j2
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: letsencrypt-prod
spec:
  acme:
    server: https://acme-v02.api.letsencrypt.org/directory
    email: admin@example.com
    privateKeySecretRef:
      name: letsencrypt-prod
    solvers:
    - http01:
        ingress:
          class: traefik
```

[Insert image: Certificats émis par cert-manager]

---

## 11. Tests et Qualité

### Tests Unitaires
```python
# tornado-server/tests/test_app.py - Extrait
def test_get_contacts():
    response = client.get('/contacts')
    assert response.status_code == 200
    assert isinstance(response.json(), list)
```

[Insert image: Rapport de tests unitaires]

### Tests d'Intégration
```yaml
# Pipeline CI - test d'intégration
integration-test:
  stage: test
  services:
    - name: postgres:15-alpine
  script:
    - pytest tests/integration/ -v
```

[Insert image: Tests d'intégration passant]

---

## 12. Gestion de Projet

### Backlog et Sprints
- **Sprint 1** : Infrastructure de base (Terraform + Ansible)
- **Sprint 2** : CI/CD et déploiements
- **Sprint 3** : Monitoring et sécurité
- **Sprint 4** : Chaos engineering et finalisation

[Insert image: Board Kanban avec tâches]

### Métriques de Projet
- **Temps passé** : ~80h sur 6 semaines
- **Commits** : 150+ commits
- **Issues résolues** : 45
- **Tests coverage** : 85%

[Insert image: Graphiques GitLab - commits et issues]

---

## 13. Démonstrations Pratiques

### Déploiement Complet
1. **Terraform** : Création des VMs
   [Insert image: terraform apply en cours]

2. **Ansible** : Configuration du cluster
   [Insert image: ansible-playbook site.yml]

3. **Application** : Déploiement en préprod
   [Insert image: kubectl get pods]

4. **Tests** : Validation fonctionnelle
   [Insert image: Application accessible]

### Scénario de Chaos
1. **Injection de panne** : Kill d'un pod
   [Insert image: Pod killed]

2. **Observation** : Alertes et métriques
   [Insert image: Spike dans Grafana]

3. **Récupération** : Auto-healing
   [Insert image: Pod redémarré automatiquement]

4. **Restauration** : Via Velero
   [Insert image: Restore complet]

---

## 14. Analyse Critique et Améliorations

### Points Forts
- **Automatisation complète** : De l'infrastructure au déploiement
- **Observabilité** : Stack monitoring complète
- **Résilience** : Tests chaos et sauvegardes
- **Sécurité** : Chiffrement et bonnes pratiques

### Axes d'Amélioration
- **GitOps** : Intégrer ArgoCD pour déploiements déclaratifs
- **Tests E2E** : Automatiser les tests end-to-end
- **Gestion secrets** : Migrer vers HashiCorp Vault
- **Performance** : Optimiser les ressources et coûts

[Insert image: Métriques de performance]

---

## 15. Conclusion

Ce projet démontre une maîtrise complète des pratiques DevOps modernes pour le déploiement d'applications cloud-native. L'approche IaC assure la reproductibilité, tandis que l'automatisation CI/CD garantit la qualité et la rapidité des déploiements. L'intégration d'outils de monitoring et de chaos engineering valide la robustesse de l'architecture.

**Compétences acquises** : Infrastructure as Code, orchestration Kubernetes, pipelines CI/CD, observabilité, sécurité opérationnelle, gestion de projet agile.

[Insert image: Application finale déployée et fonctionnelle]

### 2. Description de l'infrastructure et décisions d'architecture
- Provisioning des nœuds physiques/VM : Terraform (provider Proxmox) pour reproductibilité et traçabilité des ressources. Choix motivé par besoin d’un état déclaratif et de outputs vers les outils de configuration.
- Orchestration : k3s retenu pour sa légèreté et facilité de gestion sur VMs pédagogiques ; architecture avec rôles master / worker / cicd.
- Configuration post-provisioning : Ansible pour idempotence des configurations (rôles modulaires). Raison : séparation claire infra/app et capacité de reprise fine par rôle.
- Environnements : séparation nette test / preprod / production via namespaces et manifests distincts pour garantir parité et minimiser les risques lors des promotions.

---

### Matrice des ports, URLs et types de services (résumé technique)
| Service | Namespace | Type K8s | Ports (svc→pod) | Node/Host ports | URL / Hostname | Description courte |
|---|---:|---|---:|---:|---|---|
| ingress-controller (traefik) | kube-system | DaemonSet/NodePort | 80/TCP → 80, 443/TCP → 443 | 30080, 30443 (si NodePort) | https://<cluster-ingress-host> | Point d’entrée ingress TLS terminate, routage vers Services via Ingress CRD |
| tornado-addressbook (app) | app | Deployment + ClusterIP | 8080/TCP → 8080 | — | https://addressbook.<domain>.local | Application web Tornado, écoute 8080, readiness/liveness configurés |
| GitLab (web) | cicd | Deployment + LoadBalancer/NodePort | 80/443 → 8080/8443 (container), 22/TCP → sshd | 30022 (SSH NodePort) | https://gitlab.<domain>.local | GitLab CE (unicorn/puma), registry intégré, volumes PVC pour /var/opt/gitlab |
| GitLab Runner | cicd | Deployment | — (exec or k8s) | — | — | Executors k8s docker-in-docker ou shell selon configuration |
| Registry (GitLab/registry) | cicd | ClusterIP / LoadBalancer | 5000/5001 (registry) | — | https://registry.<domain>.local | Registry Docker avec storage PVC et auth GitLab |
| Prometheus | monitoring | StatefulSet + ClusterIP | 9090/TCP → 9090 | — | http://prometheus.<domain>.local:9090 | Scrape targets node-exporter/kube-state-metrics/application |
| Grafana | monitoring | Deployment + ClusterIP | 3000/TCP → 3000 | — | https://grafana.<domain>.local | Dashboards, datasources: Prometheus, Loki |
| Alertmanager | monitoring | Deployment + ClusterIP | 9093/TCP → 9093 | — | http://alertmanager.<domain>.local:9093 | Routing alerts, integrations (email, Slack) |
| Loki | logging | StatefulSet + ClusterIP | 3100/TCP → 3100 | — | http://loki.<domain>.local:3100 | Ingestion et requêtes logs, backend stockage PVC/object storage |
| Velero (API) | backup | Deployment + ClusterIP | 8085/TCP → 8085 | — | https://velero.<domain>.local | Orchestrateur de sauvegarde/restaure (snapshots, object store) |
| Cert-Manager | cert-manager | ClusterRole/Deployment | 9402 (metrics) | — | — | ACME + issuance (Let's Encrypt/internal CA), TLS pour ingress |
| Chaos Mesh | chaos | ClusterRole/Deployment | — | — | — | CRDs pour scénarios: pod-kill, network-delay, cpu-stress |
| node-exporter | monitoring | DaemonSet | 9100/TCP → 9100 | — | — | Metrics node (CPU/mem/disk) |
| kube-state-metrics | monitoring | Deployment | 8080/TCP → 8080 | — | — | Metrics K8s objects (deployments, pods, PVCs) |

Remarques:
- Storage class par défaut: local-path (k3s). PVC critiques (GitLab, Prometheus, Loki, Velero) provisionnés en ext4/xfs sur volumes dédiés; tailles minimales recommandées indiquées dans descriptions ci‑dessous.
- TLS: cert-manager + Issuer/ClusterIssuer pour terminator TLS sur ingress. URLs fournies ci‑dessus sont des exemples à remplacer par les outputs Terraform/Ansible (DNS interne ou /etc/hosts).
- Ports NodePort donnés à titre d’exemple — en production privilégier LoadBalancer ou external LB + ingress.

---

### 3. Terraform — rôle, bonne pratique et rationalisation
- Rôle principal : déclarer et provisionner VMs, réseaux et générer cloud-init pour bootstrap.
- Pratiques appliquées : découpage variables.tf / terraform.tfvars, outputs pour intégration Ansible, verrouillage d’état (.terraform.lock.hcl). Recommandé : backend distant et verrouillage d’état pour collaboration sécurisée des équipes.
- Outils complémentaires : linting (tflint), validation statique, séparation des modules pour réutilisabilité et tests unitaires d’IaC (ex. Terratest à prévoir).

---

### 4. Ansible — conception modulaire et sécurité
- Structure : inventory, playbooks orchestrateurs (site.yml), group_vars, roles réutilisables.
- Rôles clés : common, docker, k3s-master/client/cicd, gitlab, gitlab-runner, monitoring, velero, cert-manager, chaos-mesh.
- Principes : idempotence, templates Jinja2 pour générer manifests k8s paramétrés, variables centralisées. Chiffrement des secrets via Ansible Vault ; recommandation : migrer vers un gestionnaire de secrets centralisé (Vault/Secrets Manager) et RBAC restreint.
- Tests et qualité : ansible-lint, playbook dry-run et runners isolés pour validation avant exécution en prod.

---

### 5. GitLab CI/CD — pipeline, promotion et sécurité
- Pipeline multi-stages : build → test → image push → déploiement (test → preprod → prod). Promotion manuelle vers prod pour contrôle.
- Sécurité : variables CI protégées pour credentials, runners dédiés (k3s-cicd) pour isolation.
- Qualité : jobs de linting (YAML, Helm), tests d’intégration (si applicables) et scan d’images (SCA) avant publication.
- Évolution recommandée : basculer vers GitOps (ArgoCD/Flux) pour déclarativité complète des déploiements et rollback automatisé.

---

### 6. Kubernetes — manifests, gestion de configuration et résilience
- Artéfacts : Namespace, Deployment, Service, Ingress, HPA, ConfigMap, Secrets (K8s/Vault), Custom Resources pour Chaos Mesh.
- Conception : manifests parametrisés par environnement, readiness/liveness probes, ressources requests/limits, HPA basé sur metrics. TLS géré par cert-manager.
- Observabilité et sécurité : NetworkPolicies pour segmentation, RBAC minimisé, imagePullPolicy, probes pour gestion fine du cycle de vie.
- Rollback et stratégies : stratégies de déploiement canary/rolling, healthchecks automatisés dans pipeline pour éviter promotions non-saines.

---

### Descriptions détaillées des services déployés (technique)
- tornado-addressbook (namespace: app)
    - Type: Deployment + Service ClusterIP; Ingress pour exposition.
    - Ports: container 8080/TCP; readiness probe HTTP /health, liveness /live.
    - Volumes: aucun persistant requis pour l’app ; DB séparée si nécessaire (Postgres).
    - Ressources: requests cpu=100m mem=128Mi, limits cpu=500m mem=512Mi.
- GitLab CE (namespace: cicd)
    - Composants: web (puma), sidekiq, postgresql, redis, registry.
    - Storage: PVCs pour /var/opt/gitlab (≥50Gi pour instance pédagogique), postgresql PVC 20Gi.
    - Ports: web 80/443, ssh 22 (NodePort 30022 pour accès externe en lab), registry 5000.
    - Auth: TLS + OAuth/LDAP optionnel; backups Velero + DB dumps réguliers.
- GitLab Runner
    - Mode: k8s executor (recommended) ou docker-in-docker.
    - Sécurité: runners tagués, variables protégées.
- Prometheus / Alertmanager / Grafana / Loki
    - Prometheus: StatefulSet avec PVC (10–50Gi selon rétention), scrape interval 15s, rules pour alerting.
    - Grafana: Deployment + PVC (5Gi), datasources automatiques vers Prometheus/Loki.
    - Loki: StatefulSet avec storage backend (filesystem ou S3-compatible), retention policy configurée.
    - Alertmanager: routes et receivers, intégration runbooks via annotations.
- Velero
    - Backend: S3-compatible (minio ou objet externe).
    - Plugins: snapshot CSI pour PV snapshots si disponible.
    - Jobs: sauvegardes journalières, tests de restore automatisés en preprod via Ansible.
- Cert-Manager
    - Issuers: ClusterIssuer ACME + internal issuer pour environnements air-gapped.
    - Integration: annotations Ingress pour gestion TLS automatique.
- Chaos Mesh
    - Mode: CRDs (NetworkChaos, PodChaos, StressChaos), scénarios versionnés dans repository.
    - Sécurité: namespaces ciblés, schedules en preprod; observabilité corrélée via Prometheus.
- Node-exporter & kube-state-metrics
    - Déploiement: DaemonSet (node-exporter), Deployment (kube-state-metrics).
    - Scraping: Prometheus job discovery par labels.

---

### 7. Monitoring / Observabilité — conception et usages pédagogiques
- Stack : Prometheus (metrics + rules), Alertmanager (routing), Grafana (dashboards), Loki (logs), node-exporter, kube-state-metrics.
- Objectifs mesurables : détecter régressions CPU/mémoire, taux d’erreur applicative, latence d’API ; corréler avec logs Loki pour diagnostics.
- Alerting : règles basées sur SLO/SLA définis (ex. erreur/latence), workflows d’escalade et runbooks associés.
- Réalisation pédagogique : validation de la corrélation noir-box entre expériences chaos et alertes / comportement HPA.

---

### 8. Backup, restauration et chaos engineering
- Backup : Velero pour snapshots et sauvegarde des objets/volumes ; playbooks Ansible pour tests de restore automatisés (scripts de restauration et vérification).
- Chaos Mesh : CRs pour scénarios ciblés (pod-kill, network-delay) visant à évaluer tolérance aux pannes et la robustesse des mécanismes d’auto-réparation.
- Validation : tests réguliers de restore et jeu d’expériences chaos intégrés dans preprod pour mesurer temps de rétablissement et efficacité des sauvegardes.

---

### 9. Sécurité opérationnelle et gestion des secrets
- Principes appliqués : moindre privilège (RBAC), chiffrage des secrets (Ansible Vault → recommandation Vault), TLS obligatoire, scan d’images et dépôts privés.
- Gestion des accès : runners dédiés, utilisateurs GitLab avec rôles, accès SSH via clés gérées par Terraform/cloud-init.
- Améliorations à court terme : rotation automatisée des clés, audits réguliers et mise en place d’un EDR/IDS si besoin en production.

---

### 10. Tests, qualité et validation continue
- Tests intégrés : linting IaC (tflint, yamllint, ansible-lint), CI unitaires pour application, tests d’intégration et smoke tests post-déploiement.
- Métriques de qualité : gate CI pour build/tests avant déploiement, coverage minimum requis et scan de vulnérabilités images.
- Automatisation : jobs de vérification post-déploiement (probe endpoints, checks DB) avant promotion d’environnement.

---

### 11. Gestion de projet, méthode et compétences démontrées
- Méthode : approche agile (backlog, sprints courts, revues et rétrospectives). Priorisation basée sur risques/valeur métier.
- Artefacts : backlog, kanban/sprint board, tickets de tâches techniques et user stories, définition de “Done” incluant tests et documentation.
- Compétences démontrées : conception d’architecture, automation IaC, intégration CI/CD, monitoring, sécurité opérationnelle, rédaction de runbooks et documentation technique.
- Communication : synchronisation avec parties prenantes, comptes-rendus de sprint, démonstrations régulières des livrables.

---

### 12. Analyse critique et recommandations opérationnelles
- Forces : chaîne complète automatisée (provisioning → config → CI/CD → monitoring), modularité Ansible/Terraform, intégration de chaos engineering pour la résilience.
- Défis/axes d’amélioration :
        - Centraliser la gestion des secrets et sécuriser le state Terraform.
        - Adopter GitOps pour traçabilité et rollback automatisés.
        - Ajouter tests end-to-end automatisés et pipelines de promotion s’appuyant sur gates (healthchecks, SLO).
        - Documenter runbooks d’incident, RTO/RPO, matrices de responsabilité.
- Recommandations prioritaires : remote backend Terraform, Vault pour secrets, scans de sécurité CI, automatisation des tests de restore Velero.

---

### 13. Conclusion
Livrable pédagogique complet démontrant la maîtrise des briques IaC, orchestration, CI/CD et observabilité. Le travail illustre une démarche professionnelle : décisions justifiées, automatisation et contrôles qualité intégrés, processus agile et souci de sécurité. Les améliorations proposées (GitOps, gestion centralisée des secrets, tests automatisés) constituent la roadmap pour rendre la plateforme opérable en production.
