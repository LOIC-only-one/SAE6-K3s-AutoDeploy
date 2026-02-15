# Démonstration Pipeline CI/CD GitLab

## Scénario de démonstration : Suivi de l'état d'avancement du pipeline

### 1. Préparation - Push d'un commit
```bash
# Modifier le code de l'application
cd gitlab-project/tornado-server/
echo "# Test commit" >> README.md
git add .
git commit -m "Test pipeline demonstration"
git push origin main
```

### 2. Observation du pipeline en temps réel
```bash
# Dans GitLab Web UI : Pipelines > Dernière pipeline
# Observer les stages : build → lint → test → security → deploy-test

# Ou via CLI
gitlab-ci-pipelines list --project-id <ID>
```

### 3. Suivi des jobs individuels
```bash
# Build job
kubectl logs -f <build-pod-name> -n gitlab-runner

# Test job
kubectl logs -f <test-pod-name> -n gitlab-runner

# Deploy job
kubectl logs -f <deploy-pod-name> -n gitlab-runner
```

### 4. Vérification des déploiements successifs
```bash
# Après deploy-test
kubectl get pods -n addressbook-test

# Promotion manuelle vers preprod
# Dans GitLab : Pipelines > Manual action "deploy-preprod"

# Vérification preprod
kubectl get pods -n addressbook-preprod
curl http://tornado-preprod.k3s.local
```

### 5. Analyse des artifacts
```bash
# Télécharger les artifacts depuis GitLab
# - test-results/
# - lint-reports/
# - security-scan.json
# - coverage-badge.svg
```

### 6. Gestion des échecs
```bash
# Simuler un échec (modifier un test pour qu'il échoue)
# Observer le blocage du pipeline
# Corriger et relancer
```

## Scripts de données de test

- `add-data-preprod.sh` : Ajoute des données de test en preprod
- `add-data-prod.sh` : Ajoute des données de test en prod

Utilisation :
```bash
./add-data-preprod.sh
./add-data-prod.sh
```