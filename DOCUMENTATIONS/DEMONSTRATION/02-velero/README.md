## 2. Sauvegarde avec Velero (Disaster Recovery)

Préparer la sécurité avant de simuler une panne sur l'application *addressbook*.

### Scénario — créer la sauvegarde, supprimer le namespace, restaurer

#### 1. Créer la sauvegarde (avant suppression)
```bash
velero backup create backup-addressbook-preprod \
    --include-namespaces addressbook-preprod \
    --wait
velero backup get
velero backup describe backup-addressbook-preprod
# Vérifier que le backup est "Completed" avant de continuer
```

#### 2. Simuler la catastrophe — supprimer le namespace
```bash
kubectl delete namespace addressbook-preprod
kubectl get namespaces | grep addressbook-preprod || echo "namespace supprimé"
kubectl get pods -n addressbook-preprod || true
```

#### 3. Restaurer depuis la sauvegarde
```bash
velero restore create --from-backup backup-addressbook-preprod --wait
velero restore get
```

#### 4. Vérifier la restauration
```bash
kubectl get namespaces | grep addressbook-preprod
kubectl get all -n addressbook-preprod
curl -sS http://tornado-preprod.k3s.local/health/
```

---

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
velero restore create --from-backup backup-addressbook-prod --wait
```

### Vérifier l'état de la restauration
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
