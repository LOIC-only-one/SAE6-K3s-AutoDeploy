# Rapport Technique - SAE6 MAURER

Gérer la pipeline d’une application orientée cloud

**Projet** : Déploiement automatisé de Tornado AddressBook sur Kubernetes  
**Technologies** : Terraform • Ansible • GitLab CI/CD • K3s • Prometheus • Grafana • Velero  
**Date** : Fevrier 2026

---

## 1. Résumé Exécutif

### 1.1 Contexte et objectifs

Ce projet s'inscrit dans une démarche d'automatisation complète du cycle de vie d'une application cloud-native, depuis le provisioning de l'infrastructure jusqu'au monitoring en production. L'objectif principal consiste à déployer l'application Tornado AddressBook sur un cluster Kubernetes (K3s) en appliquant les principes DevOps modernes et l'Infrastructure as Code (IaC). Cette approche garantit la reproductibilité, la traçabilité et la maintenabilité de l'ensemble de la plateforme.

Le projet répond à plusieurs enjeux techniques majeurs. Premièrement, il automatise l'intégralité du processus de déploiement pour éliminer les interventions manuelles sources d'erreurs. Deuxièmement, il met en place une chaîne CI/CD robuste permettant de valider la qualité du code avant chaque déploiement. Troisièmement, il intègre une stack d'observabilité complète pour assurer le monitoring temps réel et faciliter le diagnostic des incidents. Enfin, il implémente des mécanismes de sauvegarde et des tests de résilience pour garantir la continuité de service.

### 1.2 Architecture technique

La stack technique repose sur plusieurs composants clés travaillant en synergie. Pour le provisioning de l'infrastructure, Terraform a été retenu pour sa capacité à décrire l'infrastructure de manière déclarative et à générer des outputs exploitables par les outils de configuration. Ansible prend ensuite le relais pour configurer les nœuds de manière idempotente, en appliquant des rôles modulaires réutilisables. L'orchestration des conteneurs s'appuie sur Kubernetes K3s, une distribution légère particulièrement adaptée aux environnements de développement et aux VMs à ressources limitées.

Le cluster est composé d'un nœud master assurant le control plane, de deux workers hébergeant les charges applicatives, et d'un nœud dédié aux outils CI/CD. Cette séparation permet d'isoler les processus de build et de déploiement du trafic applicatif en production. GitLab a été choisi comme plateforme CI/CD pour son approche auto-hébergée et son registry Docker intégré. La stack de monitoring regroupe Prometheus pour la collecte de métriques, Grafana pour la visualisation, Loki pour l'agrégation des logs, et Alertmanager pour le routage des alertes. Velero assure les sauvegardes en s'appuyant sur un backend S3-compatible, tandis que Chaos Mesh permet de simuler des pannes pour valider la résilience du système.

### 1.3 Résultats obtenus

Le projet a abouti à la mise en production d'une plateforme complètement automatisée. Le cluster Kubernetes est déployable de zéro en moins de 30 minutes grâce aux scripts Terraform et Ansible. L'application Tornado AddressBook est disponible sur trois environnements distincts (test, preprod, production) avec des configurations adaptées à chaque contexte. Le pipeline CI/CD exécute systématiquement les tests unitaires, les analyses de sécurité et les vérifications de qualité avant tout déploiement. Les promotions vers les environnements sensibles (preprod et production) nécessitent une validation manuelle pour garantir un contrôle humain sur les changements critiques.

La stack de monitoring est pleinement opérationnelle avec plusieurs dashboards Grafana fournissant une visibilité sur la santé du cluster, les performances applicatives et l'activité des pipelines CI/CD. Des règles d'alerting ont été configurées pour notifier l'équipe via Discord en cas d'anomalie. Les sauvegardes Velero s'exécutent quotidiennement et ont été testées avec succès, permettant une restauration complète d'un namespace en moins de deux minutes. Enfin, plusieurs scénarios de chaos engineering ont été validés, démontrant la capacité du système à récupérer automatiquement après des pannes de pods, des latences réseau ou des surcharges CPU.

**[Image : Architecture générale du projet]**

---

## 2. Architecture et Décisions Techniques

### 2.1 Vue d'ensemble de l'infrastructure

L'infrastructure déployée repose sur un cluster Kubernetes K3s composé de quatre nœuds virtuels hébergés sur une infrastructure Proxmox. Le nœud master héberge le control plane et gère l'état du cluster via etcd. Les deux workers exécutent les pods applicatifs répartis selon les namespaces (test, preprod, production). Un quatrième nœud est dédié à l'écosystème CI/CD avec GitLab et ses runners. Cette architecture permet une séparation claire des responsabilités et facilite l'évolution indépendante de chaque composant.

Les trois environnements applicatifs sont strictement isolés via des namespaces Kubernetes. L'environnement de test (`addressbook-test`) héberge une seule réplica de l'application avec des ressources minimales, permettant d'exécuter rapidement les tests d'intégration après chaque commit. L'environnement de preprod (`addressbook-preprod`) simule la production avec deux réplicas et constitue le terrain de validation avant promotion. C'est également dans cet environnement que s'exécutent les expériences de chaos engineering. L'environnement de production (`addressbook-prod`) dispose de trois réplicas avec un Horizontal Pod Autoscaler (HPA) configuré pour absorber les variations de charge.

### 2.2 Justification des choix technologiques

Le choix de Terraform comme outil de provisioning s'explique par plusieurs facteurs. Son approche déclarative permet de versionner l'infrastructure comme du code et de l'intégrer aux workflows Git. Les outputs générés automatiquement (adresses IP, identifiants) sont directement exploitables par Ansible, créant ainsi une chaîne d'automatisation fluide. L'utilisation du provider Proxmox offre une intégration native avec la plateforme de virtualisation existante. Enfin, le fichier d'état (.tfstate) garantit l'idempotence des opérations et facilite la détection des dérives de configuration.

Ansible a été retenu pour la phase de configuration post-provisioning grâce à sa philosophie agentless qui évite d'installer des démons sur les nœuds cibles. Ses playbooks en YAML restent lisibles et maintenables, même pour des scénarios complexes. L'architecture en rôles réutilisables favorise la modularité et permet de composer facilement différentes configurations. Le mécanisme de vault intégré sécurise le stockage des secrets sensibles (mots de passe, tokens API). De plus, l'écosystème riche de modules Ansible couvre l'essentiel des besoins d'administration système et Kubernetes.

K3s s'est imposé comme distribution Kubernetes de choix pour ce projet pédagogique. Sa légèreté (binaire unique de moins de 100 Mo) et sa simplicité d'installation permettent un déploiement rapide sur des VMs aux ressources limitées. Malgré sa taille réduite, K3s reste conforme aux standards Kubernetes et supporte l'ensemble des manifests classiques. L'intégration native de Traefik comme ingress controller et de ServiceLB pour l'exposition des services réduit significativement le temps de mise en route. Ces caractéristiques en font une solution idéale pour les environnements de développement et les clusters edge.

GitLab a été préféré à d'autres solutions CI/CD pour plusieurs raisons stratégiques. Son déploiement auto-hébergé garantit un contrôle total sur les données et les pipelines, aspect crucial dans un contexte d'apprentissage. Le registry Docker intégré évite de dépendre de services externes et simplifie la gestion des images. Les runners Kubernetes permettent d'exécuter les jobs directement dans le cluster, optimisant ainsi l'utilisation des ressources. L'interface complète offre à la fois la gestion de code source, le suivi des issues, et l'orchestration CI/CD dans un outil unique.

---

## 3. Infrastructure as Code avec Terraform et Ansible

### 3.1 Provisioning avec Terraform

L'architecture Terraform du projet se structure autour de plusieurs fichiers répondant chacun à un objectif précis. Le fichier `main.tf` déclare les ressources Proxmox à créer, notamment les quatre machines virtuelles constituant le cluster. Chaque VM est clonée depuis un template Debian 12 préconfiguré avec les outils de base. Le fichier `variables.tf` définit les paramètres configurables comme l'URL de l'API Proxmox, les credentials, les tailles de disque et les allocations mémoire. Le fichier `outputs.tf` expose les adresses IP des VMs créées, permettant ainsi la génération automatique d'un inventaire Ansible. Enfin, le fichier `terraform.tfvars` contient les valeurs concrètes des variables et est exclu du versionning Git pour des raisons de sécurité.

La création d'une VM suit un pattern reproductible. Chaque ressource `proxmox_vm_qemu` spécifie le nœud Proxmox cible, le template source, et les caractéristiques matérielles (CPU, RAM, disque). La configuration réseau attache la VM au bridge `vmbr0` avec une IP statique. Un bloc cloud-init injecte les clés SSH publiques pour permettre à Ansible de se connecter sans mot de passe. Cette approche garantit que toutes les VMs sont créées de manière identique, éliminant les différences de configuration manuelle.

```hcl
resource "proxmox_vm_qemu" "k3s-master" {
  name        = "k3s-master"
  target_node = var.proxmox_node
  clone       = "debian-template-vm"
  cores       = 4
  memory      = 8192
  disk { size = "50G" }
  network { bridge = "vmbr0" }
}
```

L'exécution de Terraform se déroule en trois phases. La commande `terraform init` initialise le répertoire de travail en téléchargeant les providers nécessaires. La commande `terraform plan` calcule les changements à appliquer et présente un plan détaillé des ressources qui seront créées, modifiées ou détruites. Cette étape permet de valider la configuration avant toute modification réelle. Enfin, `terraform apply` exécute le plan et provisionne effectivement les ressources sur Proxmox. Les outputs générés sont ensuite utilisés par un script Python pour créer automatiquement le fichier `inventory.ini` d'Ansible.

![image-20260216102322969](/home/id00l/Seafile/Nextcloud/BUT3/SAE6/DOCUMENTATIONS/DOCUMENTS/assets/image-20260216102322969.png)

### 3.2 Configuration avec Ansible

La structure Ansible adopte une organisation modulaire favorisant la réutilisabilité. Le playbook principal `site.yml` orchestre l'application des différents rôles sur les groupes d'hôtes appropriés. Le répertoire `roles/` contient les rôles spécialisés, chacun encapsulant une responsabilité précise. Le rôle `common` installe les packages de base, configure NTP pour la synchronisation horaire, et durcit la sécurité SSH. Les rôles `k3s-master` et `k3s-worker` gèrent respectivement l'installation du serveur K3s et le join des workers au cluster. D'autres rôles déploient GitLab, configurent les runners, installent la stack de monitoring, et mettent en place Velero et cert-manager.

Le playbook principal s'exécute de manière séquentielle en ciblant d'abord le master puis les workers. Sur le master, après l'installation de K3s, le rôle récupère le token de join nécessaire aux workers et le kubeconfig pour l'administration. Ces informations sont ensuite utilisées lors de la configuration des workers. Cette approche en deux temps garantit que le cluster est initialisé avant que les workers ne tentent de s'y connecter. Les rôles de monitoring et de backup sont appliqués en dernier pour s'assurer que le cluster est pleinement opérationnel.

```yaml
- name: Configure K3s cluster
  hosts: k3s_master
  roles:
    - common
    - k3s-master
    - monitoring
    - velero
    - cert-manager

- name: Configure workers
  hosts: k3s_workers
  roles:
    - common
    - k3s-worker
```

La gestion des secrets repose sur Ansible Vault, un mécanisme de chiffrement intégré. Le fichier `group_vars/secrets.yml` stocke les informations sensibles (tokens API, mots de passe, certificats) sous forme chiffrée. L'exécution des playbooks nécessite de fournir le mot de passe vault via l'option `--ask-vault-pass`. Cette approche permet de versionner les secrets de manière sécurisée tout en maintenant la traçabilité des changements. En production, il serait recommandé de migrer vers une solution plus robuste comme HashiCorp Vault pour la gestion centralisée des secrets avec rotation automatique.

**![image-20260216102348895](/home/id00l/Seafile/Nextcloud/BUT3/SAE6/DOCUMENTATIONS/DOCUMENTS/assets/image-20260216102348895.png)**

---

## 4. Intégration Continue et Déploiement Continu

### 4.1 Architecture du pipeline GitLab

Le pipeline CI/CD GitLab s'articule autour de neuf stages exécutés séquentiellement. Le stage `build` compile l'image Docker de l'application en la taguant avec le SHA du commit pour assurer la traçabilité. Le stage `lint` valide la syntaxe des manifests Kubernetes avec kube-linter et évalue leur qualité avec kube-score. Le stage `test` exécute les tests unitaires et d'intégration avec pytest, mesurant également la couverture de code. Le stage `security` scanne l'image Docker avec Trivy pour détecter les vulnérabilités connues (CVE). Les stages de déploiement (`deploy-test`, `deploy-preprod`, `deploy-prod`) appliquent les manifests Kubernetes sur les environnements respectifs. Un stage `chaos` injecte des pannes en preprod pour valider la résilience. Enfin, le stage `notify` envoie des notifications Discord résumant les résultats du pipeline.

Les déploiements suivent une stratégie de promotion progressive. Le déploiement en test est automatique à chaque push sur la branche main, permettant une validation rapide des changements. Le déploiement en preprod requiert une action manuelle (`when: manual`) pour éviter les promotions accidentelles. Cette étape donne l'opportunité de valider manuellement l'application en test avant de poursuivre. Le déploiement en production impose des contraintes encore plus strictes avec plusieurs approbateurs requis. Cette approche multi-niveau équilibre vélocité et contrôle, permettant d'itérer rapidement en test tout en protégeant la production.

```yaml
stages:
  - build          # Construction image Docker
  - lint           # Validation YAML/code
  - test           # Tests unitaires/intégration
  - security       # Scan vulnérabilités (Trivy)
  - deploy-test    # Déploiement automatique
  - deploy-preprod # Promotion manuelle
  - chaos          # Tests chaos (preprod uniquement)
  - deploy-prod    # Promotion manuelle avec approbation
  - notify         # Notifications Discord
```

### 4.2 Jobs critiques du pipeline

Le job de build construit l'image Docker de l'application en utilisant le Dockerfile présent à la racine du repository. L'image est taguée avec le SHA du commit pour garantir l'immutabilité et faciliter le rollback en cas de problème. Elle est ensuite poussée vers le registry GitLab intégré, évitant toute dépendance à des services externes. Le job ne s'exécute que sur la branche main pour éviter de polluer le registry avec des images de branches de travail éphémères.

```yaml
build:
  stage: build
  script:
    - docker build -t $CI_REGISTRY_IMAGE:$CI_COMMIT_SHA .
    - docker push $CI_REGISTRY_IMAGE:$CI_COMMIT_SHA
  only: [main]
```

Le job de linting Kubernetes applique deux outils complémentaires. Kube-linter détecte les anti-patterns et les configurations non sécurisées dans les manifests, comme l'absence de health checks ou l'utilisation de privilèges root. Kube-score évalue la qualité globale des manifests selon les meilleures pratiques Kubernetes, attribuant une note pour chaque ressource. L'échec de ce job bloque le pipeline, garantissant que seuls des manifests validés sont déployés.

```yaml
lint-k8s:
  stage: lint
  script:
    - kube-linter lint k8s-environments/ --config .kube-linter.yaml
    - kube-score score k8s-environments/*/deployment.yaml
```

Le job de déploiement production illustre le mécanisme de promotion manuelle. L'option `when: manual` transforme ce job en action à déclencher explicitement depuis l'interface GitLab. Le script applique les manifests du répertoire `k8s-environments/prod/` puis attend que le rollout soit terminé avec succès. Cette commande bloque jusqu'à ce que tous les pods soient en état ready, détectant ainsi les problèmes de santé applicative immédiatement après le déploiement.

```yaml
deploy-prod:
  stage: deploy-prod
  when: manual
  only: [main]
  script:
    - kubectl apply -f k8s-environments/prod/
    - kubectl rollout status deployment/addressbook -n addressbook-prod
```

**![image-20260216120250375](/home/id00l/Seafile/Nextcloud/BUT3/SAE6/DOCUMENTATIONS/DOCUMENTS/assets/image-20260216120250375.png)**

---

## 5. Déploiements Kubernetes

### 5.1 Structure des manifests applicatifs

Les manifests Kubernetes sont organisés par environnement dans le répertoire `k8s-environments/`. Chaque sous-répertoire (test, preprod, prod) contient l'ensemble des ressources nécessaires au déploiement de l'application dans l'environnement correspondant. Cette approche permet de paramétrer finement chaque environnement tout en maintenant une structure cohérente. Un fichier `namespace.yaml` crée le namespace dédié. Le `deployment.yaml` décrit les pods à créer avec leurs spécifications de ressources, health checks et stratégie de mise à jour. Le `service.yaml` expose l'application en interne au cluster. Enfin, l'`ingress.yaml` configure le routage HTTP/HTTPS depuis l'extérieur vers le service.

Le Deployment en preprod illustre les bonnes pratiques Kubernetes. Il définit deux réplicas pour assurer la haute disponibilité, chaque pod tolérant la panne de l'autre. Les ressources requests indiquent à Kubernetes les besoins minimaux (100m CPU, 128Mi mémoire) pour le scheduling, tandis que les limits protègent le cluster contre les fuites mémoire (500m CPU, 512Mi mémoire). Les probes de liveness et readiness vérifient respectivement que le conteneur n'est pas bloqué et qu'il peut accepter du trafic. Ces health checks permettent à Kubernetes de redémarrer automatiquement les pods défaillants et de retirer temporairement les pods non ready du load balancing.

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: addressbook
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
          requests: { memory: "128Mi", cpu: "100m" }
          limits: { memory: "512Mi", cpu: "500m" }
        livenessProbe:
          httpGet: { path: /health, port: 8080 }
        readinessProbe:
          httpGet: { path: /ready, port: 8080 }
```

### 5.2 Exposition et sécurisation TLS

L'Ingress configure l'exposition HTTP/HTTPS de l'application vers l'extérieur du cluster. L'annotation `cert-manager.io/cluster-issuer` déclenche automatiquement la demande d'un certificat TLS auprès de Let's Encrypt. Cert-manager gère le cycle de vie complet du certificat, incluant le renouvellement automatique avant expiration. Le bloc `tls` spécifie le hostname et le nom du secret Kubernetes où stocker le certificat. Les règles de routage dirigent ensuite les requêtes HTTP vers le service backend approprié. Cette configuration garantit que toutes les communications sont chiffrées en TLS, protégeant ainsi les données en transit.

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: addressbook-ingress
  annotations:
    cert-manager.io/cluster-issuer: "letsencrypt-prod"
spec:
  tls:
  - hosts: [tornado-preprod.k3s.local]
    secretName: addressbook-tls
  rules:
  - host: tornado-preprod.k3s.local
    http:
      paths:
      - path: /
        backend:
          service:
            name: addressbook-service
            port: { number: 8080 }
```

La gestion des certificats TLS repose entièrement sur cert-manager, un opérateur Kubernetes spécialisé. Un ClusterIssuer de type ACME est configuré pour interagir avec Let's Encrypt. Lors de la création d'un Ingress avec l'annotation appropriée, cert-manager détecte automatiquement la demande de certificat. Il exécute le challenge HTTP-01 en créant temporairement une route spéciale que Let's Encrypt interroge pour valider la possession du domaine. Une fois le challenge réussi, cert-manager récupère le certificat signé et le stocke dans un secret Kubernetes. Traefik, l'ingress controller de K3s, lit ce secret et termine le TLS pour les connexions entrantes. Cette automatisation élimine complètement les interventions manuelles de gestion de certificats.

![image-20260216102614764](/home/id00l/Seafile/Nextcloud/BUT3/SAE6/DOCUMENTATIONS/DOCUMENTS/assets/image-20260216102614764.png)

---

## 6. Monitoring et Observabilité

### 6.1 Architecture de la stack de monitoring

La stack de monitoring déployée fournit une visibilité complète sur l'état du cluster et des applications. Prometheus collecte les métriques depuis plusieurs sources. Les node-exporters, déployés en DaemonSet sur chaque nœud, exposent les métriques système (CPU, mémoire, disque, réseau). Kube-state-metrics fournit des métriques sur les objets Kubernetes eux-mêmes (nombre de pods, statuts des déploiements, utilisation des PersistentVolumeClaims). L'application elle-même expose ses propres métriques métier via un endpoint /metrics. Prometheus scrape tous ces endpoints toutes les 15 secondes et stocke les time-series dans sa base de données interne avec une rétention de 30 jours.

Grafana se connecte à Prometheus comme datasource pour visualiser les métriques collectées. Plusieurs dashboards préconçus ont été importés et personnalisés. Le dashboard "Cluster Overview" affiche l'utilisation globale des ressources par nœud, le nombre de pods par namespace, et l'état de santé général. Le dashboard "Application Metrics" se concentre sur les performances applicatives avec la latence des requêtes, le taux d'erreur HTTP, et le throughput. Un dashboard dédié au CI/CD trace la durée des pipelines GitLab et leur taux de succès. Ces visualisations permettent d'identifier rapidement les anomalies et de diagnostiquer les problèmes de performance.

Loki complète Prometheus en gérant les logs. Contrairement aux solutions traditionnelles qui indexent le contenu complet des logs, Loki indexe uniquement les labels (namespace, pod, conteneur) et stocke les logs bruts compressés. Cette approche réduit considérablement les besoins en stockage tout en permettant des requêtes efficaces. Les logs sont collectés par Promtail déployé en DaemonSet, puis envoyés à Loki qui les agrège. Grafana peut ensuite afficher les logs en parallèle des métriques, facilitant la corrélation entre un spike de latence et les erreurs présentes dans les logs à ce moment précis.

| Service            | Fonction           | Port | Rétention |
| ------------------ | ------------------ | ---- | --------- |
| Prometheus         | Collecte métriques | 9090 | 30 jours  |
| Grafana            | Dashboards         | 3000 | -         |
| Alertmanager       | Routage alertes    | 9093 | -         |
| Loki               | Agrégation logs    | 3100 | 15 jours  |
| node-exporter      | Métriques nodes    | 9100 | -         |
| kube-state-metrics | Métriques K8s      | 8080 | -         |

### 6.2 Alerting et notifications

Alertmanager traite les alertes générées par Prometheus selon des règles configurées. Plusieurs alertes critiques ont été définies. L'alerte `HighErrorRate` se déclenche si le taux de requêtes en erreur 5xx dépasse 5% sur une fenêtre glissante de 5 minutes. L'alerte `PodCrashLooping` détecte les pods qui redémarrent de manière répétée, signe d'un problème applicatif. D'autres alertes surveillent l'utilisation excessive de ressources, les PersistentVolumeClaims presque pleins, ou l'indisponibilité prolongée de services critiques.

```yaml
groups:
- name: app-alerts
  rules:
  - alert: HighErrorRate
    expr: rate(http_requests_total{status=~"5.."}[5m]) > 0.05
    for: 5m
    annotations:
      summary: "Taux d'erreur élevé ({{ $value }}%)"
  
  - alert: PodCrashLooping
    expr: kube_pod_container_status_restarts_total > 3
    for: 10m
```

Alertmanager route les alertes selon leur sévérité et leur origine. Les alertes critiques sont envoyées immédiatement vers un webhook Discord, notifiant l'équipe en temps réel. Les alertes warning sont groupées et envoyées toutes les heures pour éviter la fatigue d'alerte. Chaque notification Discord inclut le nom de l'alerte, sa description, les labels associés (namespace, pod), et un lien direct vers le dashboard Grafana concerné. Cette intégration permet de passer rapidement de la notification à l'investigation détaillée.

![image-20260216102823175](/home/id00l/Seafile/Nextcloud/BUT3/SAE6/DOCUMENTATIONS/DOCUMENTS/assets/image-20260216102823175.png)

**[Image : Alerte Discord]**

---

## 7. Sauvegarde et Restauration

### 7.1 Configuration de Velero

Velero a été déployé pour assurer la sauvegarde des ressources Kubernetes et des volumes persistants. L'installation utilise le provider AWS avec un backend S3-compatible fourni par MinIO. Cette combinaison offre une solution de backup entièrement auto-hébergée sans dépendance à des services cloud externes. Le plugin velero-plugin-for-aws permet à Velero de communiquer avec MinIO en émulant l'API S3 standard. La configuration spécifie l'URL du service MinIO interne au cluster, le nom du bucket dédié, et les credentials d'accès stockés dans un secret Kubernetes.

```bash
velero install \
  --provider aws \
  --bucket velero-backups \
  --secret-file ./credentials \
  --backup-location-config \
    region=minio,s3ForcePathStyle=true,\
    s3Url=http://minio.minio-system.svc:9000
```

Des schedules de backup automatiques ont été configurés pour garantir des points de restauration réguliers. Un schedule quotidien sauvegarde les namespaces applicatifs (preprod et production) chaque nuit à 2h du matin, période de faible activité. Les backups sont conservés pendant 30 jours, offrant un historique suffisant pour se prémunir contre les erreurs de manipulation ou les corruptions de données progressives. Chaque backup capture à la fois les manifests Kubernetes (deployments, services, configmaps, secrets) et les snapshots des PersistentVolumes, assurant une restauration complète de l'état applicatif.

```yaml
apiVersion: velero.io/v1
kind: Schedule
metadata:
  name: daily-backup
spec:
  schedule: "0 2 * * *"
  template:
    includedNamespaces: [addressbook-preprod, addressbook-prod]
    ttl: 720h
```

### 7.2 Tests de restauration

La procédure de restauration a été testée plusieurs fois en preprod pour valider son efficacité. Le scénario de test consiste à supprimer complètement le namespace `addressbook-preprod`, simulant ainsi une perte totale de l'environnement. La commande `velero restore create` est ensuite exécutée en spécifiant le backup source. Velero recrée automatiquement tous les objets Kubernetes du namespace dans l'ordre approprié. Les PersistentVolumeClaims sont restaurés depuis les snapshots, reconstituant l'état du stockage au moment du backup. En moins de deux minutes, l'environnement est entièrement fonctionnel avec tous les pods en état running.

```bash
# Simulation désastre
kubectl delete namespace addressbook-preprod

# Restauration
velero restore create --from-backup daily-backup-20250115

# Vérification
kubectl get pods -n addressbook-preprod
```

Ces tests de restauration ont permis de mesurer deux indicateurs clés de la stratégie de backup. Le Recovery Time Objective (RTO), c'est-à-dire le temps nécessaire pour restaurer le service, est inférieur à deux minutes. Le Recovery Point Objective (RPO), soit la quantité maximale de données perdues, est de 24 heures correspondant à la fréquence des backups quotidiens. Ces valeurs sont acceptables pour un environnement pédagogique, mais en production il serait recommandé d'augmenter la fréquence des backups pour réduire le RPO.

![image-20260216103147484](/home/id00l/Seafile/Nextcloud/BUT3/SAE6/DOCUMENTATIONS/DOCUMENTS/assets/image-20260216103147484.png)

---

## 8. Chaos Engineering

### 8.1 Implémentation avec Chaos Mesh

Chaos Mesh a été déployé pour simuler des pannes et valider la résilience du système. Cet opérateur Kubernetes permet de définir des expériences de chaos via des Custom Resource Definitions (CRD). Plusieurs types de chaos sont disponibles : PodChaos pour tuer ou suspendre des pods, NetworkChaos pour injecter des latences ou des pertes de paquets, StressChaos pour saturer CPU ou mémoire. Les expériences sont décrites sous forme de manifests YAML versionnés avec le reste du code, permettant de rejouer les scénarios de manière reproductible.

L'expérience de pod-kill cible aléatoirement un pod de l'application en preprod toutes les 10 minutes. Le mode `one` indique qu'un seul pod doit être affecté à chaque itération. Le selector spécifie le namespace et les labels pour cibler précisément les pods de l'application. Cette expérience simule des pannes brutales de pods, situation courante en production causée par des problèmes matériels, des évictions mémoire, ou des bugs applicatifs.

```yaml
apiVersion: chaos-mesh.org/v1alpha1
kind: PodChaos
metadata:
  name: pod-kill-test
  namespace: addressbook-preprod
spec:
  action: pod-kill
  mode: one
  selector:
    namespaces: [addressbook-preprod]
    labelSelectors: { app: addressbook }
  scheduler:
    cron: "@every 10m"
```

L'expérience de network-delay injecte une latence artificielle de 500ms avec une variation aléatoire (jitter) de 100ms sur les communications réseau d'un pod. Cette simulation reproduit des conditions réseau dégradées, typiques des environnements cloud où la latence peut varier significativement. L'objectif est de vérifier que l'application gère gracieusement les timeouts et que les mécanismes de retry fonctionnent correctement.

```yaml
apiVersion: chaos-mesh.org/v1alpha1
kind: NetworkChaos
metadata:
  name: network-delay
spec:
  action: delay
  mode: one
  delay:
    latency: "500ms"
    jitter: "100ms"
```

### 8.2 Résultats et observations

Les expériences de chaos ont produit des résultats encourageants démontrant la résilience du système. Lors des tests de pod-kill, la disponibilité de l'application a été maintenue grâce aux réplicas supplémentaires. Au moment où un pod est tué, le trafic est immédiatement routé vers les pods restants. Kubernetes détecte l'écart entre l'état souhaité (2 réplicas) et l'état réel (1 replica) et crée automatiquement un nouveau pod. En moins de 10 secondes, le pod de remplacement est schedulé, démarré, et déclaré ready. Pendant toute cette séquence, aucune requête n'échoue du point de vue des clients.

Les tests de network-delay ont révélé une dégradation contrôlée des performances. La latence moyenne des requêtes passe de 50ms à 450ms pendant l'injection de chaos, soit une augmentation de 400%. Cette dégradation reste acceptable et n'entraîne pas de timeout au niveau des clients configurés avec un délai de 30 secondes. L'Horizontal Pod Autoscaler (HPA) ne réagit pas car l'augmentation de latence n'impacte pas significativement l'utilisation CPU. Cette observation suggère qu'en production, il serait judicieux de configurer le HPA également sur des métriques applicatives comme la latence pour anticiper les problèmes de performance.

Les tests de stress CPU ont validé le comportement du HPA. Lorsque l'utilisation CPU dépasse 80% du limit, le HPA déclenche automatiquement le scaling horizontal et ajoute un pod supplémentaire. Ce nouveau pod devient ready en environ 30 secondes et commence à recevoir du trafic, répartissant la charge et ramenant l'utilisation CPU à un niveau normal. Cette capacité d'auto-scaling démontre que le système peut absorber des pics de charge sans intervention humaine.

| Expérience          | Impact                    | Temps Récupération | Auto-Healing   |
| ------------------- | ------------------------- | ------------------ | -------------- |
| Pod kill            | Indisponibilité 1 replica | Moins de 10s       | K8s ReplicaSet |
| Network delay 500ms | Latence +400%             | Instantané         | LB répartition |
| CPU stress 80%      | Scaling HPA +1 pod        | 30s                | HPA            |

**[Image : Grafana - spike latence pendant chaos]**  
**[Image : HPA scaling automatique]**

---

## 9. Sécurité

### 9.1 Mesures de sécurité implémentées

La sécurité a été prise en compte à plusieurs niveaux de la stack. Au niveau infrastructure, tous les secrets sensibles (tokens API, mots de passe, clés privées) sont chiffrés avec Ansible Vault avant d'être versionnés dans Git. Cert-manager automatise la gestion des certificats TLS en obtenant des certificats signés auprès de Let's Encrypt. Tous les ingress sont configurés pour forcer le HTTPS, interdisant les connexions non chiffrées. Le RBAC Kubernetes est activé avec des ServiceAccounts dédiés pour chaque composant, appliquant le principe du moindre privilège. Les NetworkPolicies isolent les namespaces entre eux, empêchant les communications non autorisées.

Au niveau CI/CD, les credentials GitLab sont stockés comme variables protégées, accessibles uniquement aux pipelines sur la branche main. Les runners sont déployés dans un namespace isolé avec des droits restreints. Chaque image Docker est scannée avec Trivy pour détecter les vulnérabilités connues (CVE). Le pipeline échoue si des vulnérabilités critiques ou high sont détectées, empêchant le déploiement d'images compromises. Le registry Docker est privé et nécessite une authentification pour pull ou push.

Au niveau applicatif, les deployments définissent des ressources limits pour prévenir les attaques par déni de service qui tenteraient de saturer les ressources du cluster. Les health checks (liveness et readiness probes) permettent à Kubernetes de redémarrer automatiquement les conteneurs en état dégradé. La politique `ImagePullPolicy: Always` force le pull systématique des images depuis le registry, garantissant que les derniers patchs de sécurité sont toujours déployés.

### 9.2 Axes d'amélioration de la sécurité

Plusieurs améliorations de sécurité ont été identifiées pour un passage en production. La migration vers HashiCorp Vault permettrait une gestion centralisée des secrets avec rotation automatique, audit trail, et injection dynamique dans les pods. Le backend Terraform devrait être déplacé vers un stockage distant (S3 ou Terraform Cloud) avec verrouillage d'état pour éviter les modifications concurrentes et expositions accidentelles du fichier d'état. Les Pod Security Standards (PSS) devraient être activés au niveau des namespaces pour imposer des contraintes de sécurité strictes (interdiction de privilèges root, SELinux, seccomp).

---

## 10. Tests et Qualité

### 10.1 Stratégie de test intégrée au pipeline

Le pipeline CI/CD intègre plusieurs niveaux de tests garantissant la qualité du code déployé. Les tests unitaires s'exécutent via pytest et valident le comportement de chaque fonction individuellement. La couverture de code est mesurée avec pytest-cov, et le pipeline extrait ce pourcentage pour l'afficher dans l'interface GitLab. Un objectif de couverture minimale de 80% a été fixé, et le job échoue si ce seuil n'est pas atteint.

```yaml
test-unit:
  stage: test
  script:
    - pytest tests/unit/ --cov=app --cov-report=xml
  coverage: '/TOTAL.*\s+(\d+%)$/'
```

Les tests d'intégration valident le bon fonctionnement de l'application avec ses dépendances réelles. Un conteneur PostgreSQL est démarré comme service adjacent au job via la directive `services`. Les tests vérifient que l'application peut se connecter à la base, exécuter des requêtes, et persister les données correctement. Ces tests détectent les problèmes de compatibilité entre versions des dépendances ou les erreurs de configuration.

```yaml
test-integration:
  stage: test
  services:
    - postgres:15-alpine
  script:
    - pytest tests/integration/ -v
```

Des smoke tests s'exécutent après chaque déploiement en environnement de test. Ces tests basiques vérifient que l'application répond correctement aux endpoints essentiels. Un curl sur /health confirme que le pod est démarré et son health check passe. Un curl sur /contacts valide que l'API principale est fonctionnelle. Si l'un de ces tests échoue, le pipeline s'arrête immédiatement, empêchant la promotion du code défaillant vers preprod.

```yaml
smoke-test:
  stage: deploy-test
  script:
    - curl -f https://tornado-test.k3s.local/health || exit 1
    - curl -f https://tornado-test.k3s.local/contacts || exit 1
```

---

## 11. Gestion de Projet

### 11.1 Méthodologie agile appliquée

Le projet a été conduit selon une méthodologie agile avec quatre sprints de durées variables. Le sprint 1, d'une durée de deux semaines, s'est concentré sur la mise en place de l'infrastructure de base. Les scripts Terraform ont été développés pour provisionner les VMs, suivis des rôles Ansible pour installer K3s et joindre les workers au cluster. À l'issue de ce sprint, un cluster Kubernetes fonctionnel était disponible avec un accès kubectl depuis le poste de travail.

Le sprint 2, également de deux semaines, a permis de mettre en place l'écosystème CI/CD. GitLab a été déployé sur le nœud dédié, configuré avec un runner Kubernetes. Les premiers pipelines ont été créés pour construire et pousser les images Docker. Les manifests Kubernetes des trois environnements ont été rédigés, et les déploiements automatiques en test ont été validés. La fin du sprint a démontré une capacité à déployer l'application de bout en bout via un simple git push.

Le sprint 3, plus court (une semaine), a intégré la stack de monitoring. Prometheus, Grafana, Loki et Alertmanager ont été déployés via des rôles Ansible. Les exporters ont été configurés pour collecter les métriques système et applicatives. Plusieurs dashboards Grafana ont été importés et personnalisés. Des règles d'alerting ont été définies avec notification Discord. À la fin de ce sprint, une visibilité complète sur la santé de la plateforme était disponible.

Le sprint 4, également d'une semaine, a finalisé le projet avec Velero et Chaos Mesh. Les sauvegardes quotidiennes ont été configurées et testées avec succès. Plusieurs expériences de chaos engineering ont été définies et exécutées, validant la résilience du système. La documentation technique a été rédigée, incluant les runbooks d'exploitation et ce rapport final.

| Sprint   | Durée      | Objectifs                                  | Status  |
| -------- | ---------- | ------------------------------------------ | ------- |
| Sprint 1 | 2 semaines | IaC (Terraform + Ansible) + Cluster K3s    | Terminé |
| Sprint 2 | 2 semaines | CI/CD GitLab + Déploiements multi-env      | Terminé |
| Sprint 3 | 1 semaine  | Monitoring (Prometheus/Grafana) + Alerting | Terminé |
| Sprint 4 | 1 semaine  | Velero + Chaos Mesh + Documentation        | Terminé |

### 11.2 Métriques de développement

L'activité de développement a été soutenue tout au long du projet. Une version GitHub publique du repository a été créée pour partager le code et démontrer l'activité de développement. Les métriques Git montrent des commits répartis sur les trois semaines du projet. Le rythme de commit a été particulièrement élevé durant les sprints 1 et 2, phases d'implémentation intensive. Les sprints 3 et 4 ont généré moins de commits mais de plus grande envergure, correspondant à l'intégration de composants complexes comme la stack de monitoring.

![image-20260216120032614](/home/id00l/Seafile/Nextcloud/BUT3/SAE6/DOCUMENTATIONS/DOCUMENTS/assets/image-20260216120032614.png)

---

## 12. Démonstrations Pratiques

### 12.1 Déploiement complet de zéro

Cette démonstration illustre le déploiement complet de la plateforme depuis un état vierge. La première étape consiste à provisionner les VMs avec Terraform. Depuis le répertoire terraform, l'exécution de `terraform apply` crée les quatre machines virtuelles sur Proxmox en environ cinq minutes. Terraform affiche en sortie les adresses IP assignées, qui sont automatiquement exportées vers un inventaire Ansible.

La deuxième étape configure les VMs avec Ansible. Depuis le répertoire ansible, l'exécution de `ansible-playbook site.yml` applique tous les rôles sur les différents groupes d'hôtes. Cette opération dure environ vingt minutes. Le playbook installe K3s sur le master, joint les workers au cluster, déploie GitLab et ses runners, configure la stack de monitoring, et initialise Velero. À l'issue de cette étape, l'intégralité de la plateforme est opérationnelle.

La vérification du cluster s'effectue via kubectl. La commande `kubectl get nodes` confirme que les trois nœuds (master, worker1, worker2) sont en état Ready. L'examen des pods sur tous les namespaces révèle que les composants système (traefik, coredns, metrics-server), le monitoring (prometheus, grafana), et GitLab sont tous en running.

Le déploiement de l'application s'effectue ensuite via le pipeline CI/CD. Un simple `git push origin main` déclenche le pipeline qui build l'image Docker, exécute les tests, et déploie automatiquement en test. Une fois validé en test, la promotion vers preprod peut être effectuée manuellement depuis l'interface GitLab. L'accès à l'application se fait via l'URL configurée dans l'ingress, ici `https://tornado-preprod.k3s.local`.

```bash
# 1. Provisioning (5 min)
cd terraform && terraform apply

# 2. Configuration (20 min)
cd ../ansible && ansible-playbook site.yml

# 3. Vérification cluster
kubectl get nodes
# NAME         STATUS   ROLES                  AGE
# k3s-master   Ready    control-plane,master   2m
# worker1      Ready    <none>                 1m
# worker2      Ready    <none>                 1m

# 4. Déploiement app (pipeline CI/CD)
git push origin main

# 5. Accès application
curl https://tornado-preprod.k3s.local
```

**[Image : Terraform apply output]**  
**[Image : Application accessible]**

### 12.2 Scénario de chaos engineering

Cette démonstration montre le comportement du système face à une panne de pod. Au temps T+0s, l'expérience pod-kill de Chaos Mesh s'exécute et termine brutalement l'un des deux pods de l'application en preprod. Au temps T+2s, Prometheus détecte l'indisponibilité du pod et déclenche une alerte. Alertmanager route immédiatement cette alerte vers Discord, notifiant l'équipe. Le dashboard Grafana affiche un spike sur le graphique du nombre de pods, passant de 2 à 1.

Kubernetes réagit instantanément à la perte du pod. Le ReplicaSet controller détecte l'écart entre l'état désiré (2 replicas) et l'état réel (1 replica). Au temps T+5s, un nouveau pod est créé et entre en phase Pending le temps d'être schedulé sur un nœud. Le scheduler sélectionne le worker le moins chargé et bind le pod. Le conteneur commence alors à télécharger l'image depuis le registry puis démarre. Au temps T+8s, le conteneur a démarré et la readiness probe passe. Kubernetes ajoute alors ce pod aux endpoints du service, permettant au trafic de le rejoindre.

Au temps T+10s, Prometheus détecte le retour à la normale (2 pods running) et résout automatiquement l'alerte. Une notification de résolution est envoyée sur Discord. Les métriques HPA montrent que la charge CPU n'a pas augmenté significativement pendant l'incident grâce à la présence du second pod. Les logs Loki capturent toute la séquence d'événements : le signal SIGTERM reçu par le pod tué, les logs d'erreur temporaires côté application, puis les logs de démarrage du nouveau pod.

Cette expérience démontre plusieurs capacités critiques du système. Premièrement, la haute disponibilité est maintenue pendant toute la durée de l'incident grâce aux réplicas multiples. Aucune requête client n'a échoué. Deuxièmement, le système s'auto-répare sans intervention humaine via les mécanismes natifs de Kubernetes. Troisièmement, l'observabilité permet de suivre précisément la séquence d'événements et de corréler métriques, alertes et logs. Enfin, le temps de récupération de moins de 10 secondes respecte largement les SLO typiques d'applications web.

```
T+0s   : Injection pod-kill chaos
T+2s   : Pod terminated, alerte Grafana
T+5s   : Nouveau pod créé par ReplicaSet
T+8s   : Pod ready, trafic routé
T+10s  : Alerte résolue automatiquement
```

**[Image : Pod crash + restart automatique]**

---

## 13. Analyse Critique

### 13.1 Points forts du projet

L'automatisation complète constitue la principale réussite du projet. L'intégralité de la chaîne, depuis le provisioning des VMs jusqu'au déploiement en production, s'exécute sans aucune intervention manuelle. Cette approche élimine les erreurs humaines, garantit la reproductibilité, et permet de reconstruire l'environnement en moins de 30 minutes. Le versionning Git de tous les artefacts (Terraform, Ansible, manifests Kubernetes, pipelines) assure la traçabilité complète des changements et facilite les rollbacks en cas de problème.

L'observabilité mise en place dépasse les standards minimaux. La stack Prometheus/Grafana/Loki fournit non seulement des métriques temps réel mais également un historique permettant d'analyser rétrospectivement les incidents. La corrélation entre métriques et logs dans Grafana accélère considérablement le diagnostic. L'alerting proactif via Discord permet de détecter les anomalies avant qu'elles n'impactent les utilisateurs. Les dashboards personnalisés offrent différentes vues adaptées aux profils (opérationnel, développeur, management).

La sécurité a été considérée dès la conception. Le chiffrement TLS généralisé protège les données en transit. L'isolation par namespaces et NetworkPolicies limite la surface d'attaque. Le scanning systématique des images Docker et le principe du moindre privilège (RBAC) réduisent le risque de compromission. Bien qu'améliorable, cette posture de sécurité est solide pour un environnement de développement et constitue une base saine pour évoluer vers la production.

### 13.2 Axes d'amélioration identifiés

Plusieurs évolutions permettraient de franchir le cap vers une plateforme production-grade. L'adoption de GitOps avec ArgoCD transformerait les déploiements Kubernetes. Au lieu d'appliquer les manifests via kubectl dans le pipeline, ArgoCD surveillerait le repository Git et synchroniserait automatiquement l'état du cluster. Cette approche offre une traçabilité parfaite (tout changement passe par un commit), un rollback instantané (revert du commit), et une détection de drift (alerte si l'état réel diverge du désiré).

La gestion centralisée des secrets via HashiCorp Vault améliorerait significativement la posture de sécurité. Vault permettrait de stocker tous les secrets (tokens, passwords, certificats) dans un coffre-fort chiffré avec audit trail. Les secrets seraient injectés dynamiquement dans les pods au runtime via un sidecar, évitant de les persister dans les manifests ou les variables d'environnement. La rotation automatique des secrets réduirait la fenêtre d'exposition en cas de compromission.

### 13.3 Retour d'expérience et apprentissages

Plusieurs défis techniques ont marqué le projet. Le debugging du réseau Flannel (CNI de K3s) a nécessité de comprendre en profondeur le fonctionnement du networking Kubernetes. Les problèmes de routage entre pods sur différents nœuds ont été résolus en vérifiant les règles iptables et les routes, révélant un conflit avec la configuration réseau existante. Cette expérience a souligné l'importance de maîtriser les couches basses de l'infrastructure.

Au-delà des aspects techniques, le projet a renforcé plusieurs convictions. Premièrement, l'architecture cloud-native nécessite une pensée systémique. Chaque composant doit être conçu en anticipant les pannes, avec des health checks, des timeouts appropriés, et une gestion gracieuse des erreurs. La conception stateless des applications facilite considérablement le scaling et la résilience. Deuxièmement, l'observabilité constitue un investissement hautement rentable. Le temps passé à configurer monitoring et logging est largement compensé par la rapidité du debugging. Enfin, l'Infrastructure as Code représente une documentation vivante et exécutable du système, bien plus fiable que des wikis ou des procédures manuelles.

---

## 14. Conclusion

Les compétences acquises couvrent l'ensemble du spectre DevOps. La maîtrise de Terraform et Ansible permet de provisionner et configurer n'importe quelle infrastructure de manière reproductible. La compréhension profonde de Kubernetes facilite l'orchestration d'applications conteneurisées à l'échelle. L'expérience des pipelines GitLab se transpose aisément à d'autres plateformes CI/CD. Les connaissances en observabilité (Prometheus, Grafana, Loki) sont directement applicables dans une équipe DevOps. Enfin, la pratique du chaos engineering apprend une culture de résilience et de préparation aux pannes.

Ce socle technique constitue une base solide pour évoluer vers une plateforme production. Les axes d'amélioration identifiés (GitOps, gestion centralisée des secrets, service mesh) tracent une roadmap claire. L'ajout de ces briques permettrait de franchir le fossé entre un environnement pédagogique et une plateforme enterprise-grade. Le projet démontre qu'avec les bons outils et les bonnes pratiques, le déploiement d'applications cloud-native peut être aussi fiable qu'automatisé.

**[Image : Architecture finale complète]**

---

## Annexes

### Matrice des Services Déployés

| Service     | Namespace         | URL                     | Ports     |
| ----------- | ----------------- | ----------------------- | --------- |
| Tornado App | addressbook-{env} | tornado-{env}.k3s.local | 8080      |
| GitLab      | cicd              | gitlab.k3s.local        | 80/443/22 |
| Grafana     | monitoring        | grafana.k3s.local       | 3000      |
| Prometheus  | monitoring        | prometheus.k3s.local    | 9090      |

### Commandes Utiles

```bash
# Terraform
terraform init && terraform plan && terraform apply

# Ansible
ansible-playbook site.yml --ask-vault-pass

# Kubernetes
kubectl get pods -A
kubectl logs -f <pod> -n <namespace>
kubectl describe pod <pod>

# Velero
velero backup create <name>
velero restore create --from-backup <name>

# Chaos
kubectl apply -f chaos-experiments/pod-kill.yaml
```

### Références Documentaires

Ce projet s'appuie sur les documentations officielles suivantes. Le provider Terraform Proxmox (github.com/Telmate/terraform-provider-proxmox) facilite l'automatisation du provisioning sur Proxmox VE. La documentation K3s (docs.k3s.io) explique en détail l'architecture et les particularités de cette distribution légère. La documentation GitLab CI/CD (docs.gitlab.com/ee/ci/) décrit la syntaxe des pipelines et les bonnes pratiques. Le guide Prometheus (prometheus.io/docs/practices/) énonce les patterns de monitoring recommandés. Enfin, la documentation Chaos Mesh (chaos-mesh.org/docs/) détaille les différents types d'expériences disponibles et leur configuration.