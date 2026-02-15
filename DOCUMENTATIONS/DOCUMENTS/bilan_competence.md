# RAPPORT PERSONNEL — SAE6.DevCloud.01  
## Bilan de compétences et validation du référentiel BUT R&T

**Étudiant** : MAURER Loïc  
**Formation** : BUT Réseaux & Télécommunications — Parcours Développement Système et Cloud  
**Projet** : Gérer le pipeline d’une application orientée Cloud

---

## Table des matières
1. [Introduction et contexte du projet](#1-introduction-et-contexte-du-projet)  
2. [Validation des 5 compétences du référentiel](#2-validation-des-5-compétences-du-référentiel)  
   2.1 [Administrer les réseaux et l’Internet](#21-administrer-les-réseaux-et-linternet)  
   2.2 [Connecter les entreprises et les usagers](#22-connecter-les-entreprises-et-les-usagers)  
   2.3 [Créer des outils et applications informatiques pour les R&T](#23-créer-des-outils-et-applications-informatiques-pour-les-rt)  
   2.4 [Orchestrer des infrastructures modulaires](#24-orchestrer-des-infrastructures-modulaires)  
   2.5 [Développer des applications](#25-développer-des-applications)  
3. [Validation des Composantes Essentielles](#3-validation-des-composantes-essentielles)  
4. [Ressources mobilisées](#4-ressources-mobilisées)  
5. [Apprentissages critiques SAE6.DevCloud.01](#5-apprentissages-critiques-sae6devcloud01)  
6. [Réflexion personnelle et professionnelle](#6-réflexion-personnelle-et-professionnelle)  
7. [Conclusion](#7-conclusion)  
8. [Annexes (preuves détaillées)](#8-annexes-preuves-détaillées)

---

## 1. Introduction et contexte du projet

### 1.1 Problématique professionnelle
En tant qu’étudiant R&T en Développement Système et Cloud, j’ai été confronté à la problématique suivante : **comment faire évoluer une application en production sans interruption de service tout en garantissant la qualité, la sécurité et la fiabilité des nouvelles fonctionnalités ?**

L’enjeu principal est de concilier **vélocité** et **stabilité opérationnelle**, en industrialisant la livraison (automatisation, contrôles qualité, sécurité) et en réduisant les risques de régression.

### 1.2 Solution mise en œuvre (synthèse)
Pour répondre à cette problématique, j’ai mis en place une **chaîne CI/CD complète et reproductible**, de l’infrastructure jusqu’au déploiement.

**Infrastructure (lab)**
- Hyperviseur : Proxmox VE 8.3.2  
- 4 VMs Debian 12 : `gitlab-vm`, `k3s-master`, `k3s-worker1`, `k3s-worker2`  
- Ressources : 32 Go RAM (total), 4 vCPU (total)

**Chaîne CI/CD**
- GitLab CE (SCM, registry, pipelines) + GitLab Runner (executor Docker)  
- Pipeline en 8 étapes : build → test → security → deploy-test → deploy-preprod → chaos → deploy-prod → notify  
- Objectif atteint : déploiements progressifs multi-environnements et mise en production contrôlée.

**Orchestration / environnements**
- Cluster K3s (1 master + 2 workers)  
- 3 environnements isolés : test / preprod / production (namespaces)  
- Scalabilité : HPA (production / preprod)  
- Sécurisation : Cert-Manager (TLS automatisé sur services critiques)

**Observabilité / résilience**
- Monitoring : Prometheus + Grafana (dashboards)  
- Logs : Loki + Promtail  
- Alerting : Alertmanager (notifications Discord)  
- Résilience : Chaos Mesh (tests de panne/latence)  
- Sauvegarde / restauration : Velero + MinIO (DR testé)

**Infrastructure as Code**
- Provisioning : Terraform  
- Configuration / déploiement : Ansible (rôles modulaires) + manifestes Kubernetes  
> Les extraits de configuration et preuves détaillées sont regroupés en annexes.

---

## 2. Validation des 5 compétences du référentiel

Cette section explique comment la SAE mobilise les compétences BUT R&T, avec un focus sur **Orchestrer** et **Développer**. Pour éviter les redondances, les preuves sont limitées à l’essentiel ; les détails (code, captures, logs) sont en annexes.

### 2.1 Administrer les réseaux et l’Internet

#### CE1.01 — Choisir des solutions et technologies réseaux adaptées
J’ai adapté les choix réseau au contexte « lab » : bridge Proxmox pour les VMs, adressage simplifié, et réseau Kubernetes géré par la couche CNI de K3s (overlay). L’exposition des services s’appuie sur les objets Kubernetes (Service/Ingress), ce qui standardise l’accès et facilite l’exploitation.

**Preuves (exemples)**
- Configuration réseau des VMs (bridge) et connectivité inter-VM.  
- Architecture K3s : DNS interne (CoreDNS), service LoadBalancer, overlay réseau.  
- Accès distant : VPN (Tailscale) pour administration du lab.  
*(Détails : Annexe A.)*

#### CE1.02 — Respecter les principes fondamentaux de la sécurité informatique
La sécurité est appliquée en « défense en profondeur » : isolation par environnements, TLS sur les services exposés, gestion des secrets, et scan de vulnérabilités dans le pipeline.

**Preuves (exemples)**
- TLS automatisé via Cert-Manager sur les services critiques.  
- Secrets : Ansible Vault + GitLab Variables + Kubernetes Secrets.  
- Trivy intégré au pipeline (blocage si vulnérabilités critiques).  
*(Détails : Annexe B.)*

#### CE1.03 — Approche rigoureuse de résolution des dysfonctionnements
Les incidents rencontrés ont été traités avec une méthode reproductible : collecte de logs → hypothèses → tests → correctif → capitalisation (documentation + intégration dans IaC).

**Preuves (exemples)**
- Incident « partition/disque VM » corrigé et intégré au rôle Ansible commun.  
- Incident Loki / registry / DNS runner résolus avec actions correctives versionnées.  
*(Détails : Annexe C.)*

---

### 2.2 Connecter les entreprises et les usagers

#### CE2.02 — Faire preuve d’une démarche scientifique
J’ai validé certaines hypothèses via des expérimentations mesurées (charge, autoscaling, chaos).

**Preuves (exemples)**
- Test de charge : observation du comportement HPA (montée/descente en replicas).  
- Chaos : injection de panne/latence, observation des impacts et alertes.  
*(Détails : Annexe D.)*

---

### 2.3 Créer des outils et applications informatiques pour les R&T

#### CE3.01 — Être à l’écoute des besoins (cahier des charges)
Le besoin SAE impose une livraison fiable : déploiement continu, contrôle qualité, sécurité, et preuve de reproductibilité. J’ai traduit cela en exigences : pipeline structuré, multi-environnements, observabilité, et procédures de rollback/restore.

**Preuves (exemples)**
- Priorisation MoSCoW et livraison progressive (MVP puis ajouts).  
- Critères de réussite : pipeline stable, déploiements progressifs, métriques/alertes.  
*(Détails : Annexe E.)*

#### CE3.02 — Documenter le travail réalisé
La documentation est organisée en deux niveaux : (1) vue d’ensemble + décisions, (2) annexes pour preuves techniques (extraits de code, logs, captures).

**Preuves (exemples)**
- README / schémas d’architecture / bilan.  
- Traçabilité par commits Git (messages descriptifs) et journal de projet.  
*(Détails : Annexe F.)*

#### CE3.04 — Choisir des outils de développement adaptés
Les outils ont été choisis pour correspondre au contexte : lab limité en ressources, besoin de reproductibilité, et stack cloud-native standard.

**Preuves (exemples)**
- Terraform + Ansible (IaC) ; K3s (léger et compatible K8s) ; GitLab CE (self-hosted).  
*(Détails : Annexe G.)*

---

### 2.4 Orchestrer des infrastructures modulaires

#### AC34.01DevCloud — Concevoir, administrer et superviser une infrastructure Cloud
J’ai conçu une architecture en couches (IaaS → IaC → PaaS → observabilité → résilience) et je l’ai rendue exploitable grâce à la supervision métriques/logs/alertes.

**Preuves clés (3 maximum)**
- Déploiement complet : Proxmox + 4 VMs + K3s + GitLab + services d’observabilité.  
- Supervision : Prometheus/Grafana + Loki + Alertmanager.  
- Traçabilité : architecture et déploiements versionnés (IaC).  
*(Détails : Annexe H.)*

#### AC34.02DevCloud — Orchestrer les ressources Cloud
L’orchestration est réalisée via K3s : déploiements déclaratifs, environnements isolés, probes, et HPA pour l’adaptation à la charge.

**Preuves clés**
- 3 environnements (namespaces) avec paramètres adaptés (replicas/ressources/HPA).  
- Test HPA validant le scaling sous charge.  
*(Détails : Annexe I.)*

#### AC34.03DevCloud — Investiguer et résoudre des incidents pour améliorer fiabilité
La fiabilité a été travaillée via (1) incident management documenté, (2) chaos engineering, (3) sauvegarde/restauration testée.

**Preuves clés**
- Incidents majeurs résolus et correctifs intégrés à l’IaC.  
- Chaos Mesh : tests de panne/latence et analyse d’impact.  
- DR : restauration validée (RTO mesuré).  
*(Détails : Annexe J.)*

---

### 2.5 Développer des applications

#### AC35.01DevCloud — Adopter les pratiques de pilotage de projet
Le projet a été planifié (18 jours / 120h), priorisé (MoSCoW) et piloté avec suivi régulier. Les risques (ressources, complexité, debugging) ont été anticipés et ajustés.

**Preuves clés**
- Planning (phases : infra → CI/CD/monitoring → sécurité/chaos/docs).  
- Risques identifiés + actions (optimisations GitLab/K3s, timeboxing, simplifications ciblées).  
*(Détails : Annexe E.)*

#### AC35.02DevCloud — Concevoir, gérer et sécuriser un environnement de microservices
Même si l’application est volontairement simple, l’infrastructure est conçue pour supporter un environnement microservices : isolation, secrets, TLS, et déploiements indépendants.

**Preuves clés**
- Isolation par namespaces + paramètres par environnement.  
- Secrets en 3 couches (Vault / GitLab / K8s) + TLS via Cert-Manager.  
*(Détails : Annexe L.)*

#### AC35.03DevCloud — Gérer son infrastructure comme du code
L’infrastructure est reproductible et versionnée : provisioning, configuration et déploiements décrits en code.

**Preuves clés**
- IaC : Terraform (VMs) + Ansible (rôles) + manifests Kubernetes + pipeline GitLab.  
- Reproductibilité : infra recréable rapidement (automatisation complète).  
*(Détails : Annexe M.)*

#### AC35.04DevCloud — Gérer une chaîne d’intégration et/ou de déploiement continu
Le pipeline couvre build/tests/sécurité/déploiements progressifs, avec garde-fous (scan, contrôles, approvals) et notifications.

**Preuves clés**
- Pipeline 8 étapes (test → preprod → prod) + notifications.  
- Déploiement sans interruption via rolling updates et mécanismes Kubernetes.  
*(Détails : Annexe N.)*

---

## 3. Validation des Composantes Essentielles

Synthèse des Composantes Essentielles mobilisées (références détaillées : sections 2.x) :

- **CE1 — Administrer** : CE1.01 à CE1.05 validées (réseau, sécurité, troubleshooting, respect du cadre, veille).  
- **CE2 — Connecter** : CE2.01 à CE2.04 validées (communication, démarche scientifique, choix adaptés, optimisation).  
- **CE3 — Programmer** : CE3.01 à CE3.05 validées (besoin, documentation, outils, choix, sécurité).  
- **CE4 — Orchestrer** : CE4.01 à CE4.05 validées (cahier des charges, doc, sécurité, veille, pratiques).  
- **CE5 — Développer** : CE5.01 à CE5.04 validées (cahier des charges, doc, bonnes pratiques, amélioration continue).  

---

## 4. Ressources mobilisées

### R6.01 — Anglais : insertion professionnelle
Lecture de documentation et ressources en anglais (K3s, GitLab CI, Prometheus/Grafana, Loki, Chaos Mesh), terminologie DevOps (pipeline, build, deploy, rollout/rollback) et conventions (noms, commits).

### R6.02 — Expression / communication professionnelles
Rédaction structurée (architecture, preuves), production de supports (schémas, dashboards), et capacité à présenter la solution et justifier les choix.

### R6.DevCloud.04 — Pilotage de solutions Cloud
Pilotage par phases, priorisation MoSCoW, optimisation des ressources (choix K3s, dimensionnement), multi-environnements, continuité de service (rolling updates, monitoring, DR, chaos).

![La méthode MoSCoW pour prioriser les tâches de vos projets](https://www.manager-go.com/assets/Uploads/Methode-Moscow.png)

---

## 5. Apprentissages critiques SAE6.DevCloud.01

| Code AC | Intitulé | Statut | Synthèse (éléments validés) |
|---|---|---|---|
| AC34.01DevCloud | Concevoir, administrer et superviser une infrastructure Cloud | VALIDÉ | Architecture et exploitation : IaC + supervision métriques/logs/alertes. |
| AC34.02DevCloud | Orchestrer les ressources Cloud | VALIDÉ | Cluster K3s + environnements isolés + HPA testé. |
| AC34.03DevCloud | Investiguer / résoudre incidents et améliorer fiabilité | VALIDÉ | Incidents documentés + chaos + DR testé (RTO mesuré). |
| AC35.01DevCloud | Adopter les pratiques de pilotage de projet | VALIDÉ | Planning, MoSCoW, gestion des risques, versioning. |
| AC35.02DevCloud | Concevoir, gérer et sécuriser un environnement de microservices | VALIDÉ | Isolation, secrets en 3 couches, TLS automatisé, approche multi-couches. |
| AC35.03DevCloud | Gérer son infrastructure comme du code | VALIDÉ | IaC complète et versionnée (Terraform/Ansible/K8s/CI). |
| AC35.04DevCloud | Gérer une chaîne d’intégration et/ou de déploiement continu | VALIDÉ | Pipeline 8 étapes, garde-fous sécurité, déploiement progressif, notifications. |

---

## 6. Réflexion personnelle et professionnelle

### 6.1 Ce que j’ai appris
Sur le plan technique, ce projet m’a confirmé que l’Infrastructure as Code et l’observabilité ne doivent pas être des “options” : elles conditionnent la reproductibilité, la stabilité et la capacité à diagnostiquer. Les tests de résilience (chaos) m’ont aussi montré l’intérêt de valider tôt le comportement en conditions dégradées, plutôt que de découvrir les failles en production.

Sur le plan organisationnel, j’ai constaté que le debugging représente une part importante sur un premier projet Kubernetes/CI/CD. La priorisation (MoSCoW) et le découpage par étapes sont essentiels pour livrer dans les délais.

### 6.2 Difficultés rencontrées et surmontées
Les difficultés principales ont été (1) la complexité multi-technos, (2) les contraintes de ressources, et (3) quelques incidents bloquants. J’ai progressé de façon incrémentale (une brique à la fois), optimisé les composants, et appliqué une méthode de troubleshooting structurée, en intégrant les correctifs au code (IaC) pour éviter les régressions.

### 6.3 Points forts et axes d’amélioration
**Points forts** : structuration (architecture + preuves), rigueur (versioning, documentation), vision end-to-end (infra → pipeline → monitoring).  
**Axes d’amélioration** : mieux estimer la part de debugging, anticiper davantage certains tests (plus tôt), et mieux paralléliser si travail en équipe.

### 6.4 Prochaines étapes d’apprentissage
Approfondir le **GitOps** (ex. ArgoCD) afin de rendre le CD encore plus déclaratif et renforcer la traçabilité (Git comme source de vérité de l’état désiré du cluster).

---

## 7. Conclusion
La SAE6.DevCloud.01 m’a permis de mettre en place une chaîne CI/CD complète et une infrastructure cloud-native reproductible. Le projet valide les apprentissages critiques du module, et démontre une capacité à concevoir, automatiser, sécuriser, superviser et fiabiliser un environnement d’exécution moderne.

---

## 8. Annexes (preuves détaillées)

- **Annexe A — Réseau & accès** : bridge Proxmox, DNS, accès VPN.  ![image-20260215144330449](/home/id00l/Seafile/Nextcloud/BUT3/SAE6/DOCUMENTATIONS/DOCUMENTS/assets/image-20260215144330449.png)

  *Configuration du bridge sur Proxmox*

  ![image-20260215144415983](/home/id00l/Seafile/Nextcloud/BUT3/SAE6/DOCUMENTATIONS/DOCUMENTS/assets/image-20260215144415983.png)

  *Affichage de l’ip sur l’interface tailscale*

- **Annexe B — Sécurité** : TLS/Cert-Manager, gestion des secrets, Trivy. 

  ![image-20260215143618943](/home/id00l/Seafile/Nextcloud/BUT3/SAE6/DOCUMENTATIONS/DOCUMENTS/assets/image-20260215143618943.png)

  *Rapport de scan trivy present dans les artifacts gitlab-ce*

- **Annexe C — Incidents & troubleshooting** : fiche incident (symptôme → cause → fix → prévention).  

  ![image-20260215144122325](/home/id00l/Seafile/Nextcloud/BUT3/SAE6/DOCUMENTATIONS/DOCUMENTS/assets/image-20260215144122325.png)

  *Analyse de log sur le dashboard Loki sur Grafana pour diagnostiquer un pod*

- **Annexe D — Expérimentations** : test HPA sous charge, chaos (panne/latence) + observations.  

  ![image-20260215143452788](/home/id00l/Seafile/Nextcloud/BUT3/SAE6/DOCUMENTATIONS/DOCUMENTS/assets/image-20260215143452788.png)

  *Logs d’expérimentation sur les pods d’addressbook-preprod via Chaos*

- **Annexe E — Exigences / MoSCoW** : exigences issues du cahier des charges, arbitrages.

  ![gantt_sae6](/home/id00l/Seafile/Nextcloud/BUT3/SAE6/DOCUMENTATIONS/DOCUMENTS/assets/gantt_sae6.png)

- **Annexe F — Documentation & traçabilité** : README, schémas, journal, conventions commits.  

![image-20260215144639421](/home/id00l/Seafile/Nextcloud/BUT3/SAE6/DOCUMENTATIONS/DOCUMENTS/assets/image-20260215144639421.png)

*Affichage des commits sur github*

- **Annexe G — Choix d’outils** : tableau comparatif (Terraform/Ansible/K3s/GitLab/Prometheus/Chaos).  

| Outil       | Rôle dans le projet                          | Avantages                                                                 | Inconvénients                                                                 |
|-------------|----------------------------------------------|---------------------------------------------------------------------------|-------------------------------------------------------------------------------|
| Terraform  | Provisionnement d'infrastructure (VMs)      | Déclaratif, idempotent, multi-cloud, versionnable                        | Courbe d'apprentissage, nécessite un état (state) à gérer                     |
| Ansible    | Configuration et déploiement d'applications | Agentless, simple (YAML), extensible via rôles, bon pour tâches ad-hoc  | Moins adapté aux changements d'état complexes, performance sur gros volumes   |
| K3s        | Orchestration de conteneurs (cluster léger) | Léger, compatible Kubernetes, facile à déployer, sécurisé par défaut     | Moins de fonctionnalités avancées que K8s full, ressources limitées en lab    |
| GitLab     | Gestion SCM, CI/CD, registry                | Intégré (SCM + pipelines), self-hosted, extensible, communauté active    | Consommation ressources, configuration complexe pour haute disponibilité      |
| Prometheus | Collecte et monitoring de métriques         | Puissant pour séries temporelles, requêtes avancées, intégrations larges | Stockage local par défaut, nécessite tuning pour scalabilité                  |
| Chaos Mesh | Tests de résilience (chaos engineering)     | Injection de pannes réalistes, visualisation impacts, intégré K8s       | Complexité de configuration, peut être disruptif si mal utilisé               |

- **Annexe H — Architecture** : schéma d’architecture global (couches) + inventaire composants.  

- **Annexe I — Orchestration** : namespaces, paramètres par env, ressources, probes, HPA.  

  ![image-20260215150026994](/home/id00l/Seafile/Nextcloud/BUT3/SAE6/DOCUMENTATIONS/DOCUMENTS/assets/image-20260215150026994.png)

  *Visualisation des différents namespaces présent sur le cluster K3s*

  ![image-20260215150116758](/home/id00l/Seafile/Nextcloud/BUT3/SAE6/DOCUMENTATIONS/DOCUMENTS/assets/image-20260215150116758.png)

  *Mesure et configuration de la HPA basé sur le serveur de metrics natif à K3s*

- **Annexe J — Résilience & DR** : Velero/MinIO

  ![image-20260215150749629](/home/id00l/Seafile/Nextcloud/BUT3/SAE6/DOCUMENTATIONS/DOCUMENTS/assets/image-20260215150749629.png)

  *Référencement d’une backup de test sur le namespace addressbook-preprod*

- **Annexe K — Microservices / sécurité runtime** : isolation, secrets, TLS, exposition.  

  ![image-20260215152134850](/home/id00l/Seafile/Nextcloud/BUT3/SAE6/DOCUMENTATIONS/DOCUMENTS/assets/image-20260215152134850.png)

  *Certificat TLS delivré pour le domaine prometheus.K3s.local*

  ![image-20260215152118389](/home/id00l/Seafile/Nextcloud/BUT3/SAE6/DOCUMENTATIONS/DOCUMENTS/assets/image-20260215152118389.png)

  *Ingress configuré pour utiliser le certificat prometheus.k3s.local*

- **Annexe L — IaC** : arborescence Terraform/Ansible/K8s, extraits représentatifs.  

  ```
  SAE6/
  ├── terraform/                 # Provisioning Proxmox (VMs, réseau, variables)
  ├── ansible/                   # Configuration & déploiement (rôles + playbooks)
  │   ├── site.yml
  │   ├── group_vars/
  │   └── roles/
  │       ├── common/ docker/
  │       ├── gitlab/ gitlab-runner/
  │       ├── k3s-master/ k3s-client/ k3s-cicd/
  │       ├── monitoring/ logging/ alertmanager/
  │       ├── cert-manager/ chaos-mesh/ velero/
  ├── k8s-environments/          # Déploiements applicatifs par environnement
  │   ├── test/ preprod/ production/
  ├── monitoring/                # Dashboards + manifests observabilité + chaos tests
  │   ├── dashboards/
  │   ├── k8s/ k8s-extras/
  │   └── chaos-experiments/
  ├── gitlab-project/            # Code application + Dockerfile + tests + k8s templates
  └── DOCUMENTATIONS/            # Rapport, preuves, démo
  ```

  *Extrait de l’arboresence du projet IaC*

  | Besoin / composant                   | Outil              | Emplacement (exemple)                                       | Preuve attendue                   |
  | ------------------------------------ | ------------------ | ----------------------------------------------------------- | --------------------------------- |
  | Création des VMs Proxmox             | Terraform          | `terraform/main.tf` + `variables.tf`                        | VMs reproductibles (plan/apply)   |
  | Paramétrage OS + Docker              | Ansible            | `ansible/roles/common` + `ansible/roles/docker`             | Idempotence + automatisation      |
  | GitLab + Registry                    | Ansible            | `ansible/roles/gitlab`                                      | GitLab déployé via code           |
  | GitLab Runner                        | Ansible            | `ansible/roles/gitlab-runner`                               | Runner enregistré automatiquement |
  | Cluster K3s (master/workers)         | Ansible            | `ansible/roles/k3s-master` / `k3s-client`                   | Cluster opérationnel              |
  | Accès CI/CD au cluster               | Ansible            | `ansible/roles/k3s-cicd`                                    | Déploiement via pipeline          |
  | Déploiements app (test/preprod/prod) | Kubernetes YAML    | `k8s-environments/*`                                        | Isolation + rolling update        |
  | Monitoring (Prom/Grafana)            | K8s YAML / Ansible | `monitoring/k8s` + `ansible/roles/monitoring`               | Dashboards + métriques            |
  | Logs (Loki/Promtail)                 | K8s YAML / Ansible | `ansible/roles/logging`                                     | Logs centralisés                  |
  | Alerting                             | K8s YAML / Ansible | `ansible/roles/alertmanager` + `monitoring/k8s-extras`      | Alertes + Discord                 |
  | TLS automatisé                       | Cert-Manager       | `ansible/roles/cert-manager` + `*/ingress.yaml`             | HTTPS sur services                |
  | Chaos tests                          | Chaos Mesh         | `ansible/roles/chaos-mesh` + `monitoring/chaos-experiments` | Pod kill / delay                  |
  | Backup/Restore                       | Velero + MinIO     | `ansible/roles/velero`                                      | DR test (restore OK)              |

- **Annexe M — CI/CD** : schéma pipeline, extraits .gitlab-ci.yml, règles/approvals/notify.

  ![image-20260215151615450](/home/id00l/Seafile/Nextcloud/BUT3/SAE6/DOCUMENTATIONS/DOCUMENTS/assets/image-20260215151615450.png)

  *Visualisation des étapes de la pipeline Gitlab-ci*

  ![image-20260215151656039](/home/id00l/Seafile/Nextcloud/BUT3/SAE6/DOCUMENTATIONS/DOCUMENTS/assets/image-20260215151656039.png)

  *Visualisation des notifications sur discord lors du passage des étapes critiques de la pipeline*

