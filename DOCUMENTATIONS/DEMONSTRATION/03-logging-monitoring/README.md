# Démonstration Monitoring et Logging

## Scénario de démonstration : Observation des métriques et logs en temps réel

### 1. Accès aux interfaces
```bash
# Grafana
open http://grafana.k3s.local
# Login: admin / admin (ou mot de passe configuré)

# Prometheus
open http://prometheus.k3s.local:9090

# Alertmanager
open http://alertmanager.k3s.local:9093

# Loki (logs)
# Accessible via Grafana > Explore > Loki
```

### 2. Exploration des dashboards Grafana
```bash
# Dashboard "Kubernetes / Compute Resources / Cluster"
# - Utilisation CPU/Mémoire des nœuds
# - Nombre de pods par namespace

# Dashboard "Kubernetes / Compute Resources / Namespace (Pods)"
# - Métriques détaillées par pod

# Dashboard "Node Exporter / Nodes"
# - Métriques système détaillées

# Dashboard "Loki Logs"
# - Requêtes de logs centralisées
```

### 3. Simulation d'alertes
```bash
# Créer une charge élevée
hey -n 1000 -c 20 http://tornado-preprod.k3s.local/addresses

# Observer dans Grafana l'augmentation des métriques

# Vérifier les alertes dans Alertmanager
kubectl get alerts -n monitoring
```

### 4. Analyse des logs
```bash
# Via Loki dans Grafana
# Query: {namespace="addressbook-preprod"}
# Observer les logs d'accès et erreurs

# Via kubectl
kubectl logs -f deployment/addressbook-api -n addressbook-preprod
```

### 5. Corrélation métriques/logs
```bash
# Lors d'une erreur applicative :
# 1. Voir l'alerte dans Alertmanager
# 2. Consulter les métriques dans Grafana
# 3. Analyser les logs détaillés dans Loki
```

### 6. Configuration des alertes Discord
```bash
# Les alertes sont automatiquement envoyées sur Discord
# Vérifier la webhook URL dans secrets.yml
# Observer les notifications lors d'incidents
```