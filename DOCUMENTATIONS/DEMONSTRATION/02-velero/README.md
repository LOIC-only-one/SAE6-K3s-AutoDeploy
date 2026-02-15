## 2. Sauvegarde avec Velero (Disaster Recovery)

Préparer la sécurité avant de simuler une panne sur l'application *addressbook*.

### Scénario de démonstration : Suppression du namespace, sauvegarde, restauration et test

#### 1. État initial - Vérifier l'application
```bash
kubectl get pods -n addressbook-preprod
kubectl get svc -n addressbook-preprod
# Tester l'accès à l'application
curl http://tornado-preprod.k3s.local
```

#### 2. Simulation de catastrophe - Suppression complète du namespace
```bash
# Supprimer tout le namespace (équivalent à une perte totale)
kubectl delete namespace addressbook-preprod
# Vérifier la suppression
kubectl get namespaces | grep addressbook
```

#### 3. Créer une sauvegarde d'urgence (si possible)
```bash
# Créer une sauvegarde du namespace avant restauration
velero backup create emergency-backup-preprod --include-namespaces addressbook-preprod --wait
velero backup get
```

#### 4. Restaurer depuis une sauvegarde existante
```bash
# Restaurer le namespace depuis une sauvegarde précédente
velero restore create restore-preprod --from-backup backup-addressbook-preprod --wait
velero restore get
```

#### 5. Vérifier la restauration
```bash
# Vérifier que le namespace est recréé
kubectl get namespaces | grep addressbook
kubectl get pods -n addressbook-preprod
kubectl get svc -n addressbook-preprod
# Tester l'application restaurée
curl http://tornado-preprod.k3s.local
```

#### 6. Validation complète
```bash
# Vérifier les métriques dans Grafana
# Vérifier les logs dans Loki
```

### Vérifier l'état du stockage de sauvegarde (S3 / MinIO)
```bash
velero backup-location get
```

### Créer une sauvegarde manuelle du namespace de production
```bash
velero backup create backup-addressbook-prod --include-namespaces addressbook
```

### Suivre l'état de la sauvegarde
```bash
velero backup get
velero backup describe backup-addressbook-prod
```

---

## 3. Simulation de panne (Chaos Engineering)

Simuler une erreur humaine ou une corruption critique en supprimant l'application.

### Suppression du déploiement principal
```bash
kubectl delete deployment addressbook-api -n addressbook
```

### Constat de la panne
```bash
kubectl get pods -n addressbook
```
*Le résultat attendu : "No resources found" ou la disparition du(s) pod(s).*

---

## 4. Restauration de l'application

Utiliser le backup créé précédemment pour restaurer l'environnement.

### Lancer la restauration
```bash
velero restore create --from-backup backup-addressbook-prod
```

### Vérifier l'état de la restauration
```bash
```bash
velero restore get
```

### Confirmer le retour à la normale
```bash
kubectl get all -n addressbook
```

---

### 🛠 Commandes de secours (Debug)

- Redémarrer Promtail (si les logs ne remontent plus) :
```bash
kubectl rollout restart daemonset loki-promtail -n monitoring
```

- Voir les logs de Velero en temps réel :
```bash
kubectl logs -n velero deployment/velero
```