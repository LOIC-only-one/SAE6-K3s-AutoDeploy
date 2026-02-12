Notions vues durant la SAE 
## Rapport technique — Notions vues durant la SAE

### 1. Résumé et objectif
Déploiement automatisé d’une application cloud-native (tornado-addressbook) sur un cluster K3s/Kubernetes. Objectifs techniques et pédagogiques : concevoir et mettre en œuvre l’infrastructure via IaC (Terraform), automatiser le provisioning et la configuration (Ansible), construire des pipelines CI/CD (GitLab), assurer observabilité et alerting (Prometheus/Grafana/Loki/Alertmanager), garantir la sauvegarde/restauration (Velero) et valider la résilience via chaos engineering (Chaos Mesh). Le travail vise aussi à démontrer des compétences en gestion de projet agile, documentation et pratiques DevOps (sécurité, tests, reprise).

---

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
