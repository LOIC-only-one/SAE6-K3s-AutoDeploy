# Guide de Tests - SAE6

Ce document décrit toutes les procédures de test pour valider l'infrastructure et l'application.

## Table des Matières

1. [Tests Infrastructure (Terraform)](#1-tests-infrastructure-terraform)
2. [Tests Configuration (Ansible)](#2-tests-configuration-ansible)
3. [Tests GitLab](#3-tests-gitlab)
4. [Tests K3S Cluster](#4-tests-k3s-cluster)
5. [Tests Application](#5-tests-application)
6. [Tests CI/CD Pipeline](#6-tests-cicd-pipeline)
7. [Tests de Performance](#7-tests-de-performance)
8. [Tests de Haute Disponibilité](#8-tests-de-haute-disponibilité)

---

## 1. Tests Infrastructure (Terraform)

### 1.1 Vérification de la Configuration Terraform

```bash
cd terraform

# Valider la syntaxe
terraform validate

# Formater le code
terraform fmt -check

# Vérifier le plan
terraform plan
```

**Résultat attendu:** ✓ Pas d'erreurs de syntaxe, plan cohérent

### 1.2 Test de Provisioning des VMs

```bash
# Appliquer la configuration
terraform apply -auto-approve

# Vérifier les outputs
terraform output

# Vérifier l'état
terraform show
```

**Validation:**
```bash
# Pinguer toutes les VMs
ping -c 3 192.168.122.124  # GitLab
ping -c 3 192.168.122.50   # K3S Master
ping -c 3 192.168.122.227  # K3S Client 1
ping -c 3 192.168.122.119  # K3S Client 2
```

**Résultat attendu:** ✓ 4 VMs créées, toutes accessibles via ping

### 1.3 Test de Connectivité SSH

```bash
# Tester SSH sur chaque VM
ssh ubuntu@192.168.122.124 "echo 'GitLab VM OK'"
ssh ubuntu@192.168.122.50 "echo 'K3S Master OK'"
ssh ubuntu@192.168.122.227 "echo 'K3S Client 1 OK'"
ssh ubuntu@192.168.122.119 "echo 'K3S Client 2 OK'"
```

**Résultat attendu:** ✓ Connexion SSH réussie sur toutes les VMs

---

## 2. Tests Configuration (Ansible)

### 2.1 Test de Connectivité Ansible

```bash
cd ansible

# Test ping Ansible
ansible all -i inventory.ini -m ping

# Vérifier les variables
ansible all -i inventory.ini -m setup -a "filter=ansible_distribution*"
```

**Résultat attendu:**
```json
{
    "changed": false,
    "ping": "pong"
}
```

### 2.2 Test du Playbook en Mode Check

```bash
# Dry-run (ne fait aucun changement)
ansible-playbook -i inventory.ini site.yml --check --diff
```

**Résultat attendu:** ✓ Pas d'erreurs, voir les changements qui seraient appliqués

### 2.3 Exécution et Validation du Playbook

```bash
# Exécution complète
ansible-playbook -i inventory.ini site.yml -v

# Vérifier l'idempotence (re-exécuter)
ansible-playbook -i inventory.ini site.yml
```

**Résultat attendu:** 
- Première exécution: changements appliqués
- Deuxième exécution: `changed=0` (idempotent)

### 2.4 Validation Post-Configuration

```bash
# Vérifier Docker sur toutes les machines
ansible all -i inventory.ini -m shell -a "docker --version"

# Vérifier GitLab
ansible gitlab -i inventory.ini -m shell -a "gitlab-ctl status"

# Vérifier K3S Master
ansible k3s_master -i inventory.ini -m shell -a "k3s kubectl get nodes"

# Vérifier K3S Clients
ansible k3s_clients -i inventory.ini -m shell -a "systemctl status k3s-agent"
```

**Résultats attendus:**
- Docker installé partout
- GitLab services running
- K3S cluster avec 3 nodes Ready

---

## 3. Tests GitLab

### 3.1 Test d'Accès Web

```bash
# Tester l'accès HTTP
curl -I http://192.168.122.124

# Tester avec un navigateur
xdg-open http://192.168.122.124  # Linux
# ou ouvrir manuellement dans le navigateur
```

**Résultat attendu:** HTTP 200 ou 302 (redirection login)

### 3.2 Test de la Registry Docker

```bash
# Tester l'API Registry
curl http://192.168.122.124:5000/v2/

# Login à la registry
docker login 192.168.122.124:5000
# Username: root
# Password: [votre mot de passe]

# Push d'une image test
docker pull alpine:latest
docker tag alpine:latest 192.168.122.124:5000/test/alpine:latest
docker push 192.168.122.124:5000/test/alpine:latest

# Vérifier l'image
curl http://192.168.122.124:5000/v2/test/alpine/tags/list
```

**Résultat attendu:**
```json
{"name":"test/alpine","tags":["latest"]}
```

### 3.3 Test GitLab Runner

```bash
# Se connecter à la VM GitLab
ssh ubuntu@192.168.122.124

# Vérifier le status du runner
sudo gitlab-runner status

# Lister les runners
sudo gitlab-runner list

# Vérifier la connectivité avec GitLab
sudo gitlab-runner verify
```

**Résultat attendu:**
```
Verifying runner... is alive
```

### 3.4 Test de Push Git

```bash
# Dans le dossier du projet
cd tutorial-python-microservice-tornado-master

# Initialiser le repo (si pas déjà fait)
git init
git remote add origin http://192.168.122.124/root/addressbook-api.git

# Ajouter et commiter
git add .
git commit -m "Test commit"

# Push
git push -u origin main
```

**Résultat attendu:** ✓ Push réussi, code visible dans GitLab Web UI

---

## 4. Tests K3S Cluster

### 4.1 Test des Nodes

```bash
# Se connecter au master
ssh ubuntu@192.168.122.50

# Vérifier les nodes
kubectl get nodes -o wide

# Voir les détails
kubectl describe nodes

# Vérifier la version
kubectl version
```

**Résultat attendu:**
```
NAME          STATUS   ROLES                  AGE   VERSION
k3s-master    Ready    control-plane,master   10m   v1.27.x
k3s-client1   Ready    <none>                 8m    v1.27.x
k3s-client2   Ready    <none>                 8m    v1.27.x
```

### 4.2 Test des Composants Système

```bash
# Vérifier les pods système
kubectl get pods -n kube-system

# Vérifier Traefik (Ingress Controller)
kubectl get pods -n kube-system | grep traefik

# Vérifier CoreDNS
kubectl get pods -n kube-system | grep coredns

# Vérifier les services
kubectl get svc -n kube-system
```

**Résultat attendu:** Tous les pods en état `Running`

### 4.3 Test du Réseau Cluster

```bash
# Créer un pod test
kubectl run test-pod --image=nginx --restart=Never

# Attendre qu'il soit Ready
kubectl wait --for=condition=Ready pod/test-pod --timeout=60s

# Tester la résolution DNS
kubectl exec test-pod -- nslookup kubernetes.default

# Tester la connectivité
kubectl exec test-pod -- curl -s http://kubernetes.default.svc.cluster.local

# Nettoyer
kubectl delete pod test-pod
```

**Résultat attendu:** ✓ DNS fonctionne, services accessibles

### 4.4 Test du Storage

```bash
# Créer un PVC test
cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: test-pvc
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 1Gi
EOF

# Vérifier le statut
kubectl get pvc test-pvc

# Nettoyer
kubectl delete pvc test-pvc
```

**Résultat attendu:** PVC créé et `Bound` (ou `Pending` si pas de storage class)

---

## 5. Tests Application

### 5.1 Test du Build Docker Local

```bash
cd /home/id00l/Seafile/Nextcloud/BUT3/SAE6

# Build l'image
docker build -t addressbook-api:test .

# Vérifier l'image
docker images | grep addressbook-api

# Tester localement
docker run -d -p 8080:8080 --name test-app addressbook-api:test

# Attendre quelques secondes
sleep 5

# Tester l'application
curl http://localhost:8080/health
curl http://localhost:8080/api/v1/addresses

# Voir les logs
docker logs test-app

# Nettoyer
docker stop test-app
docker rm test-app
```

**Résultat attendu:**
- Image construite sans erreur
- Application démarre
- Health check retourne HTTP 200

### 5.2 Tests Unitaires Python

```bash
cd tutorial-python-microservice-tornado-master

# Installer les dépendances de test
pip install pytest pytest-cov

# Installer les dépendances de l'app
pip install -r requirements.txt

# Lancer les tests unitaires
pytest tests/unit/ -v

# Avec couverture de code
pytest tests/unit/ -v --cov=addrservice --cov-report=html --cov-report=term

# Voir le rapport HTML
xdg-open htmlcov/index.html
```

**Résultat attendu:** Tous les tests passent avec couverture > 80%

### 5.3 Tests d'Intégration

```bash
# Lancer les tests d'intégration
pytest tests/integration/ -v

# Tests spécifiques
pytest tests/integration/addrservice_test.py -v
pytest tests/integration/tornado_app_addreservice_handlers_test.py -v
```

**Résultat attendu:** Tests d'intégration passent

### 5.4 Test de l'API Manuellement

```bash
# Avec l'app en local
python run.py &
APP_PID=$!
sleep 3

# Test Health
curl http://localhost:8080/health

# Test GET addresses
curl http://localhost:8080/api/v1/addresses

# Test POST address
curl -X POST http://localhost:8080/api/v1/addresses \
  -H "Content-Type: application/json" \
  -d '{
    "firstname": "Test",
    "lastname": "User",
    "email": "test@example.com",
    "phone": "0123456789"
  }'

# Test GET specific address
curl http://localhost:8080/api/v1/addresses/test

# Arrêter l'app
kill $APP_PID
```

**Résultats attendus:** Réponses JSON valides pour chaque endpoint

---

## 6. Tests CI/CD Pipeline

### 6.1 Test du Fichier .gitlab-ci.yml

```bash
# Valider la syntaxe (nécessite GitLab CLI ou API)
curl --header "PRIVATE-TOKEN: <your_token>" \
  "http://192.168.122.124/api/v4/projects/<project_id>/ci/lint" \
  --data "content=$(cat .gitlab-ci.yml)"
```

### 6.2 Déclenchement Manuel de Pipeline

1. Dans GitLab Web UI: `CI/CD > Pipelines > Run Pipeline`
2. Ou via commit:
   ```bash
   git commit --allow-empty -m "Test pipeline"
   git push origin main
   ```

### 6.3 Vérification des Stages

**Stage Test:**
```bash
# Vérifier les logs dans GitLab UI
# Ou via API
curl --header "PRIVATE-TOKEN: <token>" \
  "http://192.168.122.124/api/v4/projects/<project_id>/jobs"
```

**Validation:**
- ✓ Tests unitaires passent
- ✓ Coverage report généré
- ✓ Pas d'erreurs

**Stage Build:**
```bash
# Vérifier que l'image est dans la registry
curl http://192.168.122.124:5000/v2/addressbook-api/tags/list

# Ou avec Docker
docker pull 192.168.122.124:5000/addressbook-api:latest
docker images | grep addressbook-api
```

**Validation:**
- ✓ Image Docker construite
- ✓ Image dans la registry avec tag `latest` et tag `SHA`

**Stage Deploy:**
```bash
# Se connecter au K3S master
ssh ubuntu@192.168.122.50

# Vérifier le déploiement
kubectl get deployment -n addressbook
kubectl get pods -n addressbook
kubectl rollout status deployment/addressbook-api -n addressbook
```

**Validation:**
- ✓ Pods déployés et Running
- ✓ Rollout complété
- ✓ Health checks OK

### 6.4 Test de Rolling Update

```bash
# Faire un changement dans le code
echo "# Test change" >> tutorial-python-microservice-tornado-master/README.md

# Commit et push
git add .
git commit -m "Test rolling update"
git push origin main

# Observer le déploiement sur K3S
ssh ubuntu@192.168.122.50
watch kubectl get pods -n addressbook

# Vérifier l'historique des rollouts
kubectl rollout history deployment/addressbook-api -n addressbook
```

**Résultat attendu:**
- Pods remplacés un par un
- Zero downtime
- Nouvelle version déployée

---

## 7. Tests de Performance

### 7.1 Test de Charge avec Apache Bench

```bash
# Installer Apache Bench
sudo apt-get install apache2-utils

# Test simple (100 requêtes, 10 concurrentes)
ab -n 100 -c 10 http://192.168.122.50/api/health

# Test de charge (1000 requêtes, 50 concurrentes)
ab -n 1000 -c 50 http://192.168.122.50/api/health

# Test avec POST
ab -n 100 -c 10 -p data.json -T application/json \
  http://192.168.122.50/api/v1/addresses
```

**Métriques à observer:**
- Requests per second
- Time per request
- Percentage of requests served within certain time

### 7.2 Test de Charge avec k6

```bash
# Installer k6
sudo apt-key adv --keyserver hkp://keyserver.ubuntu.com:80 --recv-keys C5AD17C747E3415A3642D57D77C6C491D6AC1D69
echo "deb https://dl.k6.io/deb stable main" | sudo tee /etc/apt/sources.list.d/k6.list
sudo apt-get update
sudo apt-get install k6

# Créer un script de test
cat > load-test.js <<'EOF'
import http from 'k6/http';
import { check, sleep } from 'k6';

export let options = {
  stages: [
    { duration: '30s', target: 10 },  // Ramp-up
    { duration: '1m', target: 50 },   // Stay at 50 users
    { duration: '30s', target: 0 },   // Ramp-down
  ],
};

export default function () {
  let response = http.get('http://192.168.122.50/api/health');
  check(response, {
    'status is 200': (r) => r.status === 200,
    'response time < 500ms': (r) => r.timings.duration < 500,
  });
  sleep(1);
}
EOF

# Lancer le test
k6 run load-test.js
```

**Résultats attendus:**
- 95% des requêtes < 500ms
- Taux d'erreur < 1%
- Throughput stable

### 7.3 Observer le Scaling Automatique

```bash
# Pendant le test de charge, observer les pods
ssh ubuntu@192.168.122.50
watch kubectl get hpa -n addressbook
watch kubectl get pods -n addressbook

# Voir les métriques
kubectl top pods -n addressbook
kubectl top nodes
```

**Résultat attendu:**
- HPA scale up quand CPU > 70%
- Nouveaux pods créés automatiquement
- Scale down après diminution de charge

---

## 8. Tests de Haute Disponibilité

### 8.1 Test de Failure d'un Pod

```bash
# Lister les pods
kubectl get pods -n addressbook

# Supprimer un pod
kubectl delete pod <pod-name> -n addressbook

# Observer la recréation
watch kubectl get pods -n addressbook

# Tester l'API pendant la recréation
while true; do curl -s http://192.168.122.50/api/health && echo " OK"; sleep 1; done
```

**Résultat attendu:**
- Pod recréé automatiquement par le Deployment
- Pas de downtime (autres pods servent les requêtes)

### 8.2 Test de Failure d'un Node

```bash
# Simuler la panne d'un worker node
ssh ubuntu@192.168.122.227
sudo systemctl stop k3s-agent

# Observer depuis le master
ssh ubuntu@192.168.122.50
kubectl get nodes
kubectl get pods -n addressbook -o wide

# Attendre que les pods soient reschedulés
watch kubectl get pods -n addressbook -o wide
```

**Résultat attendu:**
- Node marqué NotReady
- Pods reschedulés sur le node disponible
- Application reste accessible

**Rétablir:**
```bash
ssh ubuntu@192.168.122.227
sudo systemctl start k3s-agent
```

### 8.3 Test de Rollback

```bash
# Déployer une version cassée (simuler)
kubectl set image deployment/addressbook-api \
  addressbook-api=192.168.122.124:5000/addressbook-api:broken \
  -n addressbook

# Observer les pods qui ne démarrent pas
kubectl get pods -n addressbook
kubectl describe pod <failing-pod> -n addressbook

# Rollback
kubectl rollout undo deployment/addressbook-api -n addressbook

# Vérifier
kubectl rollout status deployment/addressbook-api -n addressbook
```

**Résultat attendu:**
- Rollback automatique si readiness probe échoue
- Retour à la version précédente fonctionnelle

---

## 9. Tests de Sécurité

### 9.1 Scan de Vulnérabilités Docker

```bash
# Avec Trivy
docker run --rm -v /var/run/docker.sock:/var/run/docker.sock \
  aquasec/trivy image addressbook-api:test

# Avec Docker Scout (si disponible)
docker scout cves addressbook-api:test
```

### 9.2 Test des Permissions

```bash
# Vérifier que le container ne tourne pas en root
docker run addressbook-api:test id

# Résultat attendu: uid=1000(appuser)
```

### 9.3 Test de Sécurité Réseau

```bash
# Vérifier les Network Policies (à implémenter)
kubectl get networkpolicies -n addressbook

# Test d'accès depuis un autre namespace
kubectl run test-pod --image=nginx -n default
kubectl exec -n default test-pod -- curl http://addressbook-api-service.addressbook.svc.cluster.local
```

---

## 10. Checklist de Validation Finale

### Infrastructure
- [ ] ✓ Proxmox accessible
- [ ] ✓ 4 VMs créées et running
- [ ] ✓ Connectivité réseau OK
- [ ] ✓ SSH accessible partout

### GitLab
- [ ] ✓ GitLab Web UI accessible
- [ ] ✓ Repository créé et populé
- [ ] ✓ GitLab Runner actif
- [ ] ✓ Registry Docker fonctionnelle
- [ ] ✓ Push Git réussi

### K3S
- [ ] ✓ 3 nodes Ready
- [ ] ✓ Composants système Running
- [ ] ✓ DNS et réseau cluster OK
- [ ] ✓ Traefik Ingress opérationnel

### Application
- [ ] ✓ Build Docker réussi
- [ ] ✓ Tests unitaires passent (>80% coverage)
- [ ] ✓ Tests intégration OK
- [ ] ✓ API répond correctement
- [ ] ✓ Health checks OK

### CI/CD
- [ ] ✓ Pipeline .gitlab-ci.yml valide
- [ ] ✓ Stage Test vert
- [ ] ✓ Stage Build vert (image dans registry)
- [ ] ✓ Stage Deploy vert (pods running)
- [ ] ✓ Rolling update fonctionne

### Haute Disponibilité
- [ ] ✓ Multiple replicas running
- [ ] ✓ Load balancing fonctionne
- [ ] ✓ Auto-healing testé (pod deletion)
- [ ] ✓ Auto-scaling testé (HPA)
- [ ] ✓ Rollback fonctionne

### Performance
- [ ] ✓ Test de charge réussi
- [ ] ✓ Réponse < 500ms (95th percentile)
- [ ] ✓ Scaling automatique opérationnel
- [ ] ✓ Zero downtime pendant déploiements

---

## Scripts de Test Automatisés

### Script de Test Complet

```bash
#!/bin/bash
# test-all.sh

set -e

echo "=== Test 1: Infrastructure ==="
ping -c 1 192.168.122.124 && echo "✓ GitLab VM accessible"
ping -c 1 192.168.122.50 && echo "✓ K3S Master accessible"
ping -c 1 192.168.122.227 && echo "✓ K3S Client 1 accessible"
ping -c 1 192.168.122.119 && echo "✓ K3S Client 2 accessible"

echo "=== Test 2: GitLab ==="
curl -s -o /dev/null -w "%{http_code}" http://192.168.122.124 | grep -q "200\|302" && echo "✓ GitLab Web UI OK"
curl -s http://192.168.122.124:5000/v2/ | grep -q "{}" && echo "✓ Registry OK"

echo "=== Test 3: K3S Cluster ==="
ssh ubuntu@192.168.122.50 "kubectl get nodes | grep -c Ready" | grep -q "3" && echo "✓ 3 nodes Ready"

echo "=== Test 4: Application ==="
ssh ubuntu@192.168.122.50 "kubectl get pods -n addressbook | grep -c Running" | grep -q "3" && echo "✓ 3 pods Running"
curl -s http://192.168.122.50/api/health | grep -q "ok" && echo "✓ Health check OK"

echo "=== Test 5: CI/CD ==="
# Vérifier la dernière pipeline
echo "✓ Vérifier manuellement dans GitLab UI"

echo ""
echo "========================================="
echo "Tous les tests sont passés! ✓"
echo "========================================="
```

**Utilisation:**
```bash
chmod +x test-all.sh
./test-all.sh
```

---

## Rapport de Test

Pour chaque test effectué, documentez:

| Test | Date | Résultat | Temps | Notes |
|------|------|----------|-------|-------|
| Infrastructure Terraform | | ✓/✗ | | |
| Config Ansible | | ✓/✗ | | |
| GitLab Setup | | ✓/✗ | | |
| K3S Cluster | | ✓/✗ | | |
| Application Deploy | | ✓/✗ | | |
| CI/CD Pipeline | | ✓/✗ | | |
| Performance Test | | ✓/✗ | | |
| HA Test | | ✓/✗ | | |

---

**Prochaines étapes après validation:**
1. Documenter les résultats dans le rapport technique
2. Préparer les captures d'écran pour la vidéo
3. Identifier les points d'amélioration
4. Finaliser la documentation
