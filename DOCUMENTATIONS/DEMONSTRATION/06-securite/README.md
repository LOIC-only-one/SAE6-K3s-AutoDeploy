# Démonstration Sécurité

## Scénario de démonstration : Gestion des secrets et chiffrement

### 1. Gestion des secrets Ansible
```bash
# Afficher les secrets en clair (non recommandé)
ansible-vault view ansible/group_vars/secrets.yml

# Éditer les secrets de manière sécurisée
ansible-vault edit ansible/group_vars/secrets.yml

# Chiffrer un fichier
ansible-vault encrypt ansible/group_vars/secrets.yml

# Vérifier le chiffrement
head ansible/group_vars/secrets.yml
```

### 2. Secrets Kubernetes
```bash
# Lister les secrets
kubectl get secrets -n addressbook-preprod

# Examiner un secret
kubectl describe secret addressbook-secret -n addressbook-preprod

# Créer un secret depuis un fichier
kubectl create secret generic my-secret --from-literal=key=value -n addressbook-preprod
```

### 3. Scan de sécurité des images
```bash
# Résultats Trivy dans les artifacts du pipeline
# Vérifier les vulnérabilités HIGH/CRITICAL
cat trivy-report.json | jq '.Results[].Vulnerabilities[] | select(.Severity == "HIGH" or .Severity == "CRITICAL")'
```

### 4. TLS et certificats
```bash
# Vérifier les certificats
kubectl get certificates -n addressbook-preprod

# Examiner un certificat
kubectl describe certificate addressbook-tls -n addressbook-preprod

# Vérifier l'expiration
kubectl get certificate addressbook-tls -n addressbook-preprod -o yaml | grep notAfter
```