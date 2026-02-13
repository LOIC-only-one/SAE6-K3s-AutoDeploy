# Procédure de Démonstration : Horizontal Pod Autoscaler (HPA) pour AddressBook

Cette procédure décrit comment déployer et démontrer le Horizontal Pod Autoscaler (HPA) pour l'application AddressBook dans les environnements preprod et production.

## Prérequis

- Cluster Kubernetes opérationnel
- Accès kubectl configuré
- Manifestes Kubernetes prêts (dans `k8s-environments/`)
- **MinIO déployé** : Stockage objet pour les sauvegardes Velero
- **Velero configuré** : Sauvegarde automatique des namespaces AddressBook

## Étape 2 : Vérification du Déploiement

Vérifiez que les pods sont déployés et que l'HPA est actif :

```bash
# Pour preprod
kubectl get pods -n addressbook-preprod
kubectl get hpa -n addressbook-preprod

# Pour production
kubectl get pods -n addressbook
kubectl get hpa -n addressbook
```

Verification du pods de metrics : 

kubectl top pods -n addressbook-preprod 

## Étape 2.5 : Ajout de Données de Test

Pour démontrer les différences entre environnements, ajoutez des données spécifiques à chaque environnement :

### Pour Preprod :
```bash
cd DOCUMENTATIONS/DEMONSTRATION/01-pipeline
./add-data-preprod.sh
```

### Pour Production :
```bash
cd DOCUMENTATIONS/DEMONSTRATION/01-pipeline
./add-data-prod.sh
```

Ces scripts ajoutent des adresses différentes dans chaque environnement, permettant de vérifier l'isolation des données.

Vérifiez les données :
```bash
curl -k https://tornado-preprod.k3s.local/addresses
curl -k https://tornado.k3s.local/addresses
```

## Étape 3 : Démonstration de la Mise à l'Échelle

Pour démontrer l'autoscaling, nous allons simuler une charge élevée sur l'application.

### Méthode Manuelle : Utilisation d'un Load Generator (recommandé)

Installez un outil de génération de charge comme `hey` ou utilisez un pod busybox pour simuler des requêtes.

Installation de `hey` :

```bash
go install github.com/rakyll/hey@latest
```

### Observation du Scaling

Surveillez le nombre de pods :

```bash
watch kubectl get pods -n addressbook-preprod
# ou
watch kubectl get hpa -n addressbook-preprod
```

L'HPA devrait automatiquement augmenter le nombre de replicas lorsque l'utilisation CPU dépasse 70% ou mémoire 80%.

### Configuration HPA

- **Preprod** : Min 2, Max 4 replicas
- **Production** : Min 3, Max 10 replicas, avec politiques de scaling avancées

## Notes

- Le scaling up en production est plus agressif (jusqu'à 100% par minute) pour répondre rapidement à la charge.
- Le scale-down est plus conservateur (50% par minute) pour éviter les oscillations.
- Assurez-vous que les metrics server est installé dans le cluster pour que l'HPA fonctionne.

## Sauvegarde et Récupération (Bonus)

Votre infrastructure inclut maintenant Velero avec MinIO pour la sauvegarde :

### Vérifier les sauvegardes :
```bash
velero backup get
kubectl get schedules -n velero
```

### Créer une sauvegarde manuelle :
```bash
velero backup create emergency-backup --include-namespaces addressbook-preprod
```

### Restaurer depuis une sauvegarde :
```bash
velero restore create restore-test --from-backup test-backup
```

### Accéder à MinIO :
```bash
# Via port-forward
kubectl port-forward -n minio-system svc/minio 9000:9000
# Puis accéder à http://localhost:9000 (minioadmin/minioadmin)
```