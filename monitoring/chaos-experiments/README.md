# Chaos Engineering - Tests de Résilience Intégrés

## Vue d'ensemble

Les tests Chaos Engineering sont maintenant **intégrés au pipeline CI/CD GitLab** et s'exécutent automatiquement après chaque déploiement en preprod.

## Philosophie des tests

### Quand les tests s'exécutent ?
- ✅ **Automatiquement** après un déploiement réussi en preprod
- ✅ **Sur preprod uniquement** (jamais sur production)
- ✅ **Conditionnellement** à la présence d'un déploiement actif

### Types de tests
1. **Échec de pods** (25%) - Test de la récupération automatique
2. **Délai réseau** (100ms) - Test de la tolérance aux latences

### Rapports et visibilité
- 📊 **Rapport JSON** généré automatiquement
- 📢 **Notifications Discord** en temps réel
- 📈 **Métriques collectées** : redémarrages, temps de réponse, disponibilité

## Architecture

```
Déploiement Preprod → Tests Chaos → Rapport → Notification
       ↓                    ↓            ↓           ↓
   Manuel (GitLab)    Automatique   JSON       Discord
```

## Fichiers de configuration

### Tests Chaos
- `k8s-environments/preprod/chaos-pod-failure.yaml` - Test d'arrêt de pods
- `k8s-environments/preprod/chaos-network-delay.yaml` - Test de délai réseau

### Pipeline GitLab
- Job `chaos-testing` : Exécution des tests
- Job `chaos-report` : Génération et publication du rapport

## Métriques collectées

### Par test :
- **Durée d'exécution**
- **Résultat** (réussi/échoué)
- **Métriques spécifiques** :
  - Nombre de pods prêts/total
  - Redémarrages pendant le test
  - Temps de réponse moyen

### Rapport global :
- Nombre total de tests
- Taux de réussite
- Durée totale des tests

## Accès aux rapports

Les rapports sont disponibles dans :
- **GitLab Artifacts** : `chaos-report.json`
- **Notifications Discord** : Résumé automatique
- **Logs du pipeline** : Détails complets

## Sécurité et fiabilité

- **allow_failure: true** - Les échecs de tests n'arrêtent pas le pipeline
- **Nettoyage automatique** - Suppression des expérimentations après chaque test
- **Time-outs** - Durées limitées pour éviter les blocages
- **Métriques de santé** - Vérification de l'état du cluster avant/après

## Exemple de rapport

```json
{
  "pipeline_id": "12345",
  "commit_sha": "abc123",
  "environment": "preprod",
  "start_time": "2026-02-11T10:00:00Z",
  "end_time": "2026-02-11T10:05:00Z",
  "tests": [
    {
      "name": "Pod Failure 25%",
      "duration_seconds": 120,
      "result": "passed",
      "metrics": {
        "pods_ready": 3,
        "total_pods": 4,
        "restarts_during_test": 1
      }
    }
  ]
}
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
