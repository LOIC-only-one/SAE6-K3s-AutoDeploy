# Démonstration Chaos Engineering

## Scénario de démonstration : Injection de pannes et observation de la résilience

### 1. État initial
```bash
# Vérifier l'état de l'application
kubectl get pods -n addressbook-preprod
kubectl get hpa -n addressbook-preprod
curl http://tornado-preprod.k3s.local
```

### 2. Expérience 1 : Kill d'un pod
```bash
# Appliquer l'expérience chaos
kubectl apply -f monitoring/chaos-experiments/pod-kill.yaml

# Observer en temps réel
watch kubectl get pods -n addressbook-preprod
watch kubectl get events -n addressbook-preprod

# Vérifier la récupération automatique
kubectl get pods -n addressbook-preprod
curl http://tornado-preprod.k3s.local
```

### 3. Expérience 2 : Délai réseau
```bash
# Créer un fichier chaos pour délai réseau
cat > network-delay.yaml << EOF
apiVersion: chaos-mesh.org/v1alpha1
kind: NetworkChaos
metadata:
  name: network-delay
  namespace: addressbook-preprod
spec:
  action: delay
  mode: all
  selector:
    namespaces:
      - addressbook-preprod
  delay:
    latency: "100ms"
    jitter: "10ms"
  duration: "30s"
EOF

kubectl apply -f network-delay.yaml

# Tester la latence
time curl http://tornado-preprod.k3s.local
```

### 4. Observation dans les outils de monitoring
```bash
# Grafana : Observer les métriques pendant le chaos
# - Augmentation des erreurs
# - Changement dans les métriques de performance

# Alertmanager : Vérifier si des alertes se déclenchent

# Logs Loki : Analyser les logs pendant l'incident
```

### 5. Nettoyage
```bash
# Supprimer les expériences chaos
kubectl delete networkchaos network-delay -n addressbook-preprod
kubectl delete podchaos pod-kill-chaos -n addressbook-preprod

# Vérifier le retour à la normale
kubectl get pods -n addressbook-preprod
```

### 6. Analyse post-chaos
```bash
# Durée de récupération
# Impact sur les utilisateurs
# Efficacité des mécanismes de résilience
# Corrélation avec les métriques de monitoring
```