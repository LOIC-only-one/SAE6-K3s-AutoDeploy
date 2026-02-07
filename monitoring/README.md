# Stack de Monitoring - SAE6 BUT3

Cette stack de monitoring permet de superviser l'ensemble de l'infrastructure K3S ainsi que les services externes (GitLab, GitLab Runner).

## 🏗️ Architecture

La stack de monitoring est composée de :

- **Prometheus** : Collecte et stockage des métriques
- **Grafana** : Visualisation et dashboards
- **Node Exporter** : Métriques système des nœuds
- **Kube-state-metrics** : Métriques Kubernetes

## 📁 Structure

```
monitoring/
├── k8s/                              # Manifestes Kubernetes
│   ├── 00-namespace.yaml             # Namespace monitoring
│   ├── 01-prometheus-config.yaml     # Configuration Prometheus
│   ├── 02-prometheus-rbac.yaml       # RBAC Prometheus
│   ├── 03-prometheus-deployment.yaml # Déploiement Prometheus
│   ├── 04-node-exporter.yaml         # Node Exporter (DaemonSet)
│   ├── 05-kube-state-metrics.yaml    # Kube-state-metrics
│   ├── 06-grafana-config.yaml        # Configuration Grafana
│   └── 07-grafana-deployment.yaml    # Déploiement Grafana (template Ansible)
├── dashboards/                       # Dashboards Grafana JSON
│   ├── k3s-cluster-overview.json     # Vue d'ensemble cluster K3S
│   └── infrastructure-services.json  # Services infrastructure
└── README.md                         # Documentation
```

## 🚀 Déploiement

### Avec Ansible (Recommandé)

Le déploiement complet se fait via Ansible :

```bash
cd ansible
ansible-playbook -i inventory.ini site.yml
```

Le rôle `monitoring` sera automatiquement déployé après la configuration du cluster K3S.

### Déploiement manuel

Si vous souhaitez déployer uniquement le monitoring :

```bash
cd ansible
ansible-playbook -i inventory.ini site.yml --tags monitoring
```

Ou déploiement manuel avec kubectl :

```bash
# Créer le namespace
kubectl apply -f monitoring/k8s/00-namespace.yaml

# Déployer Prometheus
kubectl apply -f monitoring/k8s/01-prometheus-config.yaml
kubectl apply -f monitoring/k8s/02-prometheus-rbac.yaml
kubectl apply -f monitoring/k8s/03-prometheus-deployment.yaml

# Déployer les exporters
kubectl apply -f monitoring/k8s/04-node-exporter.yaml
kubectl apply -f monitoring/k8s/05-kube-state-metrics.yaml

# Déployer Grafana
kubectl apply -f monitoring/k8s/06-grafana-config.yaml
kubectl apply -f monitoring/k8s/07-grafana-deployment.yaml

# Créer la ConfigMap des dashboards
kubectl create configmap grafana-dashboards \
  --from-file=monitoring/dashboards/ \
  --namespace=monitoring
```

## 🔍 Accès aux interfaces

### Grafana

- **URL NodePort** : `http://<node-ip>:30300`
- **URL Ingress** : `http://grafana.maurer.local`
- **Username** : `admin`
- **Password** : Défini dans `ansible/group_vars/all.yml` (variable `grafana_admin_password`)

### Prometheus

- **URL interne** : `http://prometheus.monitoring.svc.cluster.local:9090`
- Pour accéder depuis l'extérieur, faire un port-forward :
  ```bash
  kubectl port-forward -n monitoring svc/prometheus 9090:9090
  ```

## 📊 Dashboards disponibles

### 1. K3S Cluster Overview
- **UID** : `k3s-cluster-overview`
- **Contenu** :
  - État des pods (Running, Pending, Failed)
  - Nombre de nœuds et namespaces
  - Utilisation CPU et mémoire des nœuds
  - Trafic réseau
  - Usage disque

### 2. Infrastructure Services Overview
- **UID** : `infra-services-overview`
- **Contenu** :
  - État des services (GitLab, GitLab Runner, Prometheus, Node Exporter)
  - Utilisation CPU/Mémoire de l'infrastructure
  - Load average système

## 🔧 Configuration

### Prometheus

La configuration Prometheus est définie dans [k8s/01-prometheus-config.yaml](k8s/01-prometheus-config.yaml).

**Jobs de scraping configurés** :
- `prometheus` : Auto-monitoring
- `kubernetes-apiservers` : API Server K8S
- `kubernetes-nodes` : Nœuds K8S
- `kubernetes-pods` : Pods avec annotation `prometheus.io/scrape: "true"`
- `kubernetes-services` : Services avec probe
- `node-exporter` : Métriques système
- `kube-state-metrics` : Métriques Kubernetes
- `gitlab` : GitLab (à configurer)
- `gitlab-runner` : GitLab Runner (à configurer)

### Grafana

**Datasources** :
- Prometheus (par défaut) : `http://prometheus:9090`

**Provisioning** :
- Les dashboards sont automatiquement provisionnés via ConfigMap
- Les datasources sont configurés via ConfigMap

### Monitoring des services externes

Pour monitorer GitLab et GitLab Runner, vous devez installer Node Exporter sur ces serveurs :

```bash
# Sur le serveur GitLab et Runner
wget https://github.com/prometheus/node_exporter/releases/download/v1.7.0/node_exporter-1.7.0.linux-amd64.tar.gz
tar xvfz node_exporter-1.7.0.linux-amd64.tar.gz
sudo cp node_exporter-1.7.0.linux-amd64/node_exporter /usr/local/bin/
sudo useradd -rs /bin/false node_exporter

# Créer le service systemd
sudo tee /etc/systemd/system/node_exporter.service << EOF
[Unit]
Description=Node Exporter
After=network.target

[Service]
User=node_exporter
Group=node_exporter
Type=simple
ExecStart=/usr/local/bin/node_exporter

[Install]
WantedBy=multi-user.target
EOF

# Démarrer le service
sudo systemctl daemon-reload
sudo systemctl enable --now node_exporter
```

Ensuite, mettre à jour la configuration Prometheus pour ajouter les targets.

## 📝 Variables Ansible

Dans `ansible/group_vars/all.yml` :

```yaml
grafana_admin_password: "VotreMotDePasseSecurise"
```

## 🔐 Sécurité

- **Chiffrer les secrets** : En production, utilisez `ansible-vault` pour chiffrer les mots de passe
  ```bash
  ansible-vault encrypt ansible/group_vars/all.yml
  ```

- **RBAC** : Prometheus dispose de permissions limitées via RBAC
- **Network Policies** : À implémenter si nécessaire pour isoler le namespace monitoring

## 🛠️ Maintenance

### Vérifier l'état des pods

```bash
kubectl get pods -n monitoring
```

### Consulter les logs

```bash
# Prometheus
kubectl logs -n monitoring -l app=prometheus

# Grafana
kubectl logs -n monitoring -l app=grafana

# Node Exporter
kubectl logs -n monitoring -l app=node-exporter
```

### Mise à jour des dashboards

Pour mettre à jour un dashboard :

```bash
kubectl create configmap grafana-dashboards \
  --from-file=monitoring/dashboards/ \
  --namespace=monitoring \
  --dry-run=client -o yaml | kubectl apply -f -

# Redémarrer Grafana pour recharger
kubectl rollout restart deployment/grafana -n monitoring
```

## 📈 Métriques importantes

### Kubernetes
- `kube_pod_status_phase` : État des pods
- `kube_deployment_status_replicas` : Nombre de replicas
- `kube_node_status_condition` : État des nœuds

### Système
- `node_cpu_seconds_total` : Utilisation CPU
- `node_memory_MemAvailable_bytes` : Mémoire disponible
- `node_filesystem_avail_bytes` : Espace disque disponible
- `node_network_receive_bytes_total` : Trafic réseau entrant
- `node_network_transmit_bytes_total` : Trafic réseau sortant

## 🐛 Troubleshooting

### Grafana ne démarre pas

```bash
# Vérifier les logs
kubectl logs -n monitoring -l app=grafana

# Vérifier le secret
kubectl get secret grafana-admin -n monitoring -o yaml
```

### Prometheus ne collecte pas de métriques

```bash
# Vérifier la configuration
kubectl get configmap prometheus-config -n monitoring -o yaml

# Vérifier les targets dans l'UI Prometheus
# Status > Targets
```

### Les dashboards n'apparaissent pas

```bash
# Vérifier la ConfigMap
kubectl get configmap grafana-dashboards -n monitoring

# Vérifier les logs Grafana pour les erreurs de provisioning
kubectl logs -n monitoring -l app=grafana | grep -i dashboard
```

## 📚 Ressources

- [Prometheus Documentation](https://prometheus.io/docs/)
- [Grafana Documentation](https://grafana.com/docs/)
- [Node Exporter](https://github.com/prometheus/node_exporter)
- [kube-state-metrics](https://github.com/kubernetes/kube-state-metrics)
