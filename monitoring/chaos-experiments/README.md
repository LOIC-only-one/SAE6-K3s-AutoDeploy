# Chaos Engineering - Expériences de résilience

## Vue d'ensemble

Ce dossier contient les expériences Chaos Engineering pour tester la résilience de l'application et de l'infrastructure.

## Installation de Chaos Mesh

```bash
cd monitoring
./install-chaos-mesh.sh
```

## Accès au Dashboard

```bash
kubectl port-forward -n chaos-mesh svc/chaos-dashboard 2333:2333
```

Ouvrez http://localhost:2333

## Expériences disponibles

### 1. Pod Failure (pod-kill.yaml)
Tue aléatoirement des pods pour tester la récupération automatique.

```bash
kubectl apply -f chaos-experiments/pod-kill.yaml
```

### 2. Network Delay (network-delay.yaml)
Introduit de la latence réseau pour tester la tolérance aux délais.

```bash
kubectl apply -f chaos-experiments/network-delay.yaml
```

### 3. Network Loss (network-loss.yaml)
Simule la perte de paquets réseau.

```bash
kubectl apply -f chaos-experiments/network-loss.yaml
```

### 4. CPU Stress (cpu-stress.yaml)
Stresse le CPU pour tester le comportement sous charge.

```bash
kubectl apply -f chaos-experiments/cpu-stress.yaml
```

### 5. Memory Stress (memory-stress.yaml)
Stresse la mémoire pour tester les limites de ressources.

```bash
kubectl apply -f chaos-experiments/memory-stress.yaml
```

## Arrêter une expérience

```bash
kubectl delete -f chaos-experiments/<experiment-file>.yaml
```

Ou via le dashboard Chaos Mesh.

## Bonnes pratiques

1. **Commencer en test** : Toujours tester en environnement de test d'abord
2. **Monitorer** : Surveiller Grafana pendant les expériences
3. **Documenter** : Noter les résultats et les améliorations
4. **Progresser** : Commencer par des perturbations légères
5. **Planifier** : Annoncer les expériences à l'équipe

## Métriques à surveiller

- Temps de récupération des pods
- Taux d'erreur HTTP
- Latence des requêtes
- Utilisation des ressources
- Alertes déclenchées

## Résultats attendus

L'application devrait :
- Se rétablir automatiquement après la perte d'un pod
- Maintenir un service dégradé mais fonctionnel sous stress
- Déclencher les alertes appropriées
- Respecter les SLAs même avec des perturbations
