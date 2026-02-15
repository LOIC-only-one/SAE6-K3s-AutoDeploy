# Procédure de Démonstration : Horizontal Pod Autoscaler (HPA) pour AddressBook

Cette procédure décrit comment déployer et démontrer le Horizontal Pod Autoscaler (HPA) pour l'application AddressBook dans les environnements preprod et production.

## Scénario de démonstration : Test de montée en charge et observation des effets sur le cluster

### 1. Préparation - État initial du cluster
```bash
# Vérifier l'état initial des pods et HPA
kubectl get pods -n addressbook-preprod
kubectl get hpa -n addressbook-preprod
kubectl top nodes  # Utilisation CPU/Mémoire des nœuds
kubectl top pods -n addressbook-preprod  # Utilisation des pods
```

### 2. Lancement du test de charge
```bash
# Utiliser hey pour générer de la charge
hey -n 10000 -c 50 -q 10 http://tornado-preprod.k3s.local/addresses

# Ou utiliser un script simple
for i in {1..1000}; do
  curl -s http://tornado-preprod.k3s.local/addresses > /dev/null &
done
wait
```

### 3. Observation en temps réel
```bash
# Terminal 1 : Suivre le scaling des pods
watch kubectl get pods -n addressbook-preprod

# Terminal 2 : Suivre les métriques HPA
watch kubectl get hpa -n addressbook-preprod

# Terminal 3 : Observer l'utilisation des ressources
watch kubectl top pods -n addressbook-preprod
watch kubectl top nodes
```

### 4. Vérification dans Grafana
- Ouvrir Grafana : http://grafana.k3s.local
- Dashboard "Kubernetes / Compute Resources / Cluster"
- Observer l'augmentation de CPU/Mémoire
- Dashboard "Kubernetes / Compute Resources / Namespace (Pods)"
- Voir les nouveaux pods apparaître

### 5. Analyse post-test
```bash
# Vérifier les événements
kubectl get events -n addressbook-preprod --sort-by=.metadata.creationTimestamp

# Vérifier les logs de l'HPA
kubectl describe hpa addressbook-hpa -n addressbook-preprod

# Comparer les métriques avant/après
kubectl top pods -n addressbook-preprod
```

### 6. Nettoyage - Scale down automatique
```bash
# Arrêter la charge et observer le scale down
# L'HPA devrait réduire automatiquement le nombre de replicas
watch kubectl get pods -n addressbook-preprod
```