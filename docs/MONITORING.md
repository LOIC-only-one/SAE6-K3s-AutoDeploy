# Monitoring avec Prometheus et Grafana

## Architecture

L'infrastructure de monitoring est déployée automatiquement sur la VM GitLab et comprend :

- **Prometheus** : Collecte et stockage des métriques
- **Grafana** : Visualisation et dashboards
- **Node Exporter** : Métriques système (CPU, RAM, disque, réseau)

## Accès

### Prometheus
- **URL** : `http://<ip-gitlab>:9090`
- Interface web pour requêtes PromQL et exploration des métriques

### Grafana
- **URL** : `http://<ip-gitlab>:3000`
- **Utilisateur** : `admin`
- **Mot de passe** : `GrafanaAdmin2026!` (configurable dans site.yml)
- Datasource Prometheus pré-configurée

## Métriques collectées

### 1. Métriques système (Node Exporter)
- CPU : utilisation, load average
- Mémoire : RAM, swap
- Disque : espace, I/O
- Réseau : trafic, erreurs
- Processus : nombre, états

### 2. Métriques GitLab
- Jobs CI/CD : durée, succès/échecs
- Runners : disponibilité, jobs en attente
- Repository : taille, nombre de commits
- Utilisateurs : connexions, activité

### 3. Métriques Docker
- Containers : état, ressources
- Images : taille, nombre
- Volumes : utilisation

## Dashboards Grafana recommandés

### Importer des dashboards pré-faits

1. **Node Exporter Full** (ID: 1860)
   - Dashboard complet pour les métriques système
   - Grafana UI → Dashboards → Import → ID: 1860

2. **Docker monitoring** (ID: 893)
   - Surveillance des containers Docker
   - Grafana UI → Dashboards → Import → ID: 893

3. **GitLab monitoring** (ID: 13946)
   - Métriques GitLab CI/CD
   - Grafana UI → Dashboards → Import → ID: 13946

## Requêtes PromQL utiles

### CPU
```promql
# Utilisation CPU par cœur
100 - (avg by (instance, cpu) (irate(node_cpu_seconds_total{mode="idle"}[5m])) * 100)

# Load average
node_load1
```

### Mémoire
```promql
# Mémoire disponible
node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes * 100

# Utilisation RAM
100 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes * 100)
```

### Disque
```promql
# Espace disque libre
node_filesystem_avail_bytes{fstype!="tmpfs"} / node_filesystem_size_bytes{fstype!="tmpfs"} * 100
```

### GitLab
```promql
# Jobs CI/CD en cours
gitlab_ci_pipeline_duration_seconds

# Runners disponibles
gitlab_ci_runner_online_status
```

## Alertes

Pour configurer des alertes dans Grafana :

1. Créez un dashboard avec une requête
2. Cliquez sur le panel → Edit → Alert
3. Définissez les conditions (ex: CPU > 80%)
4. Configurez les notifications (email, Slack, etc.)

## Extensions possibles

- **cAdvisor** : Métriques détaillées des containers
- **Alertmanager** : Gestion centralisée des alertes
- **Loki** : Agrégation de logs
- **Jaeger** : Tracing distribué

## Troubleshooting

### Prometheus ne collecte pas les métriques
```bash
# Vérifier les targets dans Prometheus
curl http://localhost:9090/api/v1/targets

# Vérifier les logs
docker logs prometheus
```

### Grafana ne se connecte pas à Prometheus
```bash
# Tester la connexion
curl http://localhost:9090/api/v1/query?query=up

# Vérifier la datasource dans Grafana
# Settings → Data Sources → Prometheus → Test
```

### Node Exporter ne démarre pas
```bash
docker logs node-exporter
docker restart node-exporter
```
