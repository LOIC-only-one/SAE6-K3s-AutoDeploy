# Déploiement de la Stack de Monitoring

## 🚀 Déploiement Rapide

### Avec Ansible (Recommandé)

```bash
# Déployer toute l'infrastructure y compris le monitoring
cd ansible
ansible-playbook -i inventory.ini site.yml

# Ou déployer uniquement le monitoring (si K3S est déjà configuré)
ansible-playbook -i inventory.ini deploy-monitoring.yml
```

### Déploiement Manuel avec kubectl

```bash
# Se connecter au master K3S
ssh ubuntu@192.168.122.50

# Exporter le kubeconfig
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml

# Créer le namespace
kubectl apply -f /path/to/monitoring/k8s/00-namespace.yaml

# Déployer Prometheus
kubectl apply -f /path/to/monitoring/k8s/01-prometheus-config.yaml
kubectl apply -f /path/to/monitoring/k8s/02-prometheus-rbac.yaml
kubectl apply -f /path/to/monitoring/k8s/03-prometheus-deployment.yaml

# Déployer les exporters
kubectl apply -f /path/to/monitoring/k8s/04-node-exporter.yaml
kubectl apply -f /path/to/monitoring/k8s/05-kube-state-metrics.yaml

# Créer la ConfigMap des dashboards
kubectl create configmap grafana-dashboards \
  --from-file=/path/to/monitoring/dashboards/ \
  --namespace=monitoring

# Déployer Grafana (remplacer {{ grafana_admin_password }} par votre mot de passe)
kubectl apply -f /path/to/monitoring/k8s/06-grafana-config.yaml
kubectl apply -f /path/to/monitoring/k8s/07-grafana-deployment.yaml
```

## ✅ Vérification du Déploiement

```bash
# Vérifier que tous les pods sont en état Running
kubectl get pods -n monitoring

# Attendre que tous les pods soient ready
kubectl wait --for=condition=ready pod --all -n monitoring --timeout=300s

# Vérifier les services
kubectl get svc -n monitoring

# Vérifier l'ingress
kubectl get ingress -n monitoring
```

## 🌐 Accès aux Interfaces

### Grafana

**NodePort (Accès direct par IP):**
```bash
http://192.168.122.50:30300
```

**Ingress (Ajouter dans /etc/hosts):**
```bash
# Ajouter cette ligne dans /etc/hosts
192.168.122.50 grafana.maurer.local

# Puis accéder via
http://grafana.maurer.local
```

**Credentials:**
- Username: `admin`
- Password: Défini dans `ansible/group_vars/all.yml` (variable `grafana_admin_password`)

### Prometheus

**Port-forward pour accès local:**
```bash
kubectl port-forward -n monitoring svc/prometheus 9090:9090

# Puis accéder via
http://localhost:9090
```

**URL interne (depuis un pod dans le cluster):**
```bash
http://prometheus.monitoring.svc.cluster.local:9090
```

## 📊 Dashboards Disponibles

Une fois connecté à Grafana, vous trouverez 2 dashboards pré-configurés:

1. **K3S Cluster Overview** (UID: `k3s-cluster-overview`)
   - Vue d'ensemble du cluster
   - État des pods
   - Utilisation des ressources (CPU, Mémoire, Disque, Réseau)
   - Métriques des nœuds

2. **Infrastructure Services Overview** (UID: `infra-services-overview`)
   - État des services infrastructure
   - Monitoring GitLab, GitLab Runner
   - Métriques système globales
   - Load average

## 🔧 Configuration Post-Déploiement

### Ajouter le Monitoring des Services Externes

Pour monitorer GitLab et GitLab Runner, installer Node Exporter sur ces machines:

```bash
# Se connecter à la VM GitLab
ssh ubuntu@192.168.122.124

# Télécharger et installer Node Exporter
wget https://github.com/prometheus/node_exporter/releases/download/v1.7.0/node_exporter-1.7.0.linux-amd64.tar.gz
tar xvfz node_exporter-1.7.0.linux-amd64.tar.gz
sudo cp node_exporter-1.7.0.linux-amd64/node_exporter /usr/local/bin/
sudo useradd -rs /bin/false node_exporter

# Créer le service systemd
sudo tee /etc/systemd/system/node_exporter.service << 'EOF'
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

# Vérifier
curl http://localhost:9100/metrics
```

### Mettre à jour la configuration Prometheus

Éditer le ConfigMap Prometheus pour ajouter les targets GitLab/Runner:

```bash
kubectl edit configmap prometheus-config -n monitoring
```

Ajouter dans la section `scrape_configs`:

```yaml
      # GitLab Server
      - job_name: 'gitlab'
        static_configs:
          - targets: ['192.168.122.124:9100']
            labels:
              service: 'gitlab'
              environment: 'production'

      # GitLab Runner
      - job_name: 'gitlab-runner'
        static_configs:
          - targets: ['192.168.122.124:9100']
            labels:
              service: 'gitlab-runner'
              environment: 'production'
```

Redémarrer Prometheus:
```bash
kubectl rollout restart deployment/prometheus -n monitoring
```

## 🧪 Test du Monitoring

### Vérifier Prometheus

```bash
# Port-forward Prometheus
kubectl port-forward -n monitoring svc/prometheus 9090:9090

# Ouvrir dans le navigateur
http://localhost:9090

# Vérifier les targets: Status > Targets
# Toutes doivent être UP
```

### Vérifier Grafana

```bash
# Accéder à Grafana
http://192.168.122.50:30300

# Se connecter avec admin / <password>
# Naviguer vers Dashboards
# Ouvrir "K3S Cluster Overview"
# Vérifier que les graphiques affichent des données
```

### Tester les Métriques

Quelques requêtes PromQL utiles:

```promql
# Nombre de pods running
sum(kube_pod_status_phase{phase="Running"})

# CPU usage par nœud
100 - (avg by (instance) (irate(node_cpu_seconds_total{mode="idle"}[5m])) * 100)

# Mémoire disponible
node_memory_MemAvailable_bytes

# Nombre de nœuds
count(kube_node_info)
```

## 🐛 Troubleshooting

### Les pods ne démarrent pas

```bash
# Vérifier les événements
kubectl get events -n monitoring --sort-by='.lastTimestamp'

# Vérifier les logs
kubectl logs -n monitoring -l app=prometheus
kubectl logs -n monitoring -l app=grafana

# Vérifier les ressources
kubectl describe pod -n monitoring <pod-name>
```

### Grafana ne se connecte pas à Prometheus

```bash
# Vérifier que Prometheus est accessible
kubectl exec -n monitoring -it <grafana-pod> -- wget -O- http://prometheus:9090/-/healthy

# Vérifier la ConfigMap datasources
kubectl get configmap grafana-datasources -n monitoring -o yaml
```

### Pas de métriques dans Prometheus

```bash
# Vérifier les targets
kubectl port-forward -n monitoring svc/prometheus 9090:9090
# Ouvrir http://localhost:9090/targets

# Vérifier les permissions RBAC
kubectl get clusterrolebinding prometheus -o yaml

# Vérifier la configuration
kubectl get configmap prometheus-config -n monitoring -o yaml
```

### Les dashboards n'apparaissent pas dans Grafana

```bash
# Vérifier la ConfigMap des dashboards
kubectl get configmap grafana-dashboards -n monitoring

# Recréer la ConfigMap
kubectl delete configmap grafana-dashboards -n monitoring
kubectl create configmap grafana-dashboards \
  --from-file=monitoring/dashboards/ \
  --namespace=monitoring

# Redémarrer Grafana
kubectl rollout restart deployment/grafana -n monitoring
```

## 📦 Mise à Jour

### Mettre à jour les dashboards

```bash
# Éditer les fichiers JSON dans monitoring/dashboards/
# Puis redéployer avec Ansible
cd ansible
ansible-playbook -i inventory.ini deploy-monitoring.yml

# Ou manuellement
kubectl create configmap grafana-dashboards \
  --from-file=monitoring/dashboards/ \
  --namespace=monitoring \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl rollout restart deployment/grafana -n monitoring
```

### Mettre à jour la configuration Prometheus

```bash
# Éditer monitoring/k8s/01-prometheus-config.yaml
# Appliquer les changements
kubectl apply -f monitoring/k8s/01-prometheus-config.yaml

# Recharger la configuration sans redémarrer
kubectl exec -n monitoring <prometheus-pod> -- killall -HUP prometheus

# Ou redémarrer
kubectl rollout restart deployment/prometheus -n monitoring
```

## 🗑️ Désinstallation

```bash
# Supprimer tous les composants du monitoring
kubectl delete namespace monitoring

# Ou supprimer manuellement
kubectl delete -f monitoring/k8s/
```

## 📚 Plus d'Informations

Consultez le [README complet du monitoring](../monitoring/README.md) pour plus de détails sur:
- Architecture détaillée
- Configuration avancée
- Métriques disponibles
- Alerting (à venir)
- Best practices
