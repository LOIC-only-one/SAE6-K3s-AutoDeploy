# Configuration Terraform - Infrastructure SAE6

## Fonctionnalités

### ✅ Resize automatique du disque
Le fichier `cloud-init-user.yml` est automatiquement déployé sur Proxmox et utilisé par toutes les VMs pour :
- Redimensionner automatiquement la partition principale au démarrage
- Supprimer la partition swap (non nécessaire pour Kubernetes)
- Nettoyer le cache APT pour économiser l'espace disque
- Configurer un nettoyage hebdomadaire automatique

### 📦 VMs créées
- **gitlab-vm** : 8GB RAM, 2 vCPU, 100GB disque (GitLab + Registry)
- **k3s-master** : 4GB RAM, 2 vCPU, 100GB disque
- **k3s-client1** : 2GB RAM, 2 vCPU, 100GB disque  
- **k3s-client2** : 2GB RAM, 2 vCPU, 100GB disque

## Déploiement

### 1. Configuration SSH vers Proxmox
Assurez-vous que vous pouvez vous connecter en SSH à Proxmox sans mot de passe :
```bash
ssh-copy-id root@pve.maurer.local
```

### 2. Variables Terraform
Créez ou vérifiez le fichier `terraform.tfvars` :
```hcl
proxmox_api_url          = "https://pve.maurer.local:8006/api2/json"
proxmox_host             = "pve.maurer.local"
proxmox_node             = "pve"
proxmox_api_token_id     = "root@pam!terraform"
proxmox_api_token_secret = "votre-token-secret"
storage_name             = "local-lvm"
```

### 3. Déploiement de l'infrastructure
```bash
cd terraform

# Initialiser Terraform
terraform init

# Valider la configuration
terraform validate

# Planifier les changements
terraform plan -out=tfplan

# Appliquer les changements
terraform apply tfplan
```

Le workflow Terraform :
1. ✅ Déploie automatiquement `cloud-init-user.yml` sur Proxmox dans `/var/lib/vz/snippets/`
2. ✅ Crée les 4 VMs avec la configuration cloud-init
3. ✅ Au premier démarrage, chaque VM redimensionne automatiquement son disque à 100GB
4. ✅ Génère l'inventaire Ansible dans `../ansible/inventory.ini`

### 4. Configuration avec Ansible
```bash
cd ../ansible
ansible-playbook -i inventory.ini site.yml
```

## Résolution de problèmes

### Le cloud-init ne fonctionne pas
Vérifiez que le fichier est bien déployé sur Proxmox :
```bash
ssh root@pve.maurer.local "cat /var/lib/vz/snippets/cloud-init-user.yml"
```

### Le disque n'est pas redimensionné
Connectez-vous à la VM et vérifiez les logs cloud-init :
```bash
ssh toto@<ip-vm>
sudo cat /var/log/cloud-init.log
sudo lsblk
```

### Redéployer le cloud-init
Si vous modifiez `cloud-init-user.yml`, Terraform le redéploiera automatiquement :
```bash
terraform plan
terraform apply
```

## Structure des fichiers

```
terraform/
├── main.tf                    # Configuration principale avec null_resource pour cloud-init
├── variables.tf               # Variables (URL Proxmox, tokens, etc.)
├── outputs.tf                 # Outputs (IPs des VMs)
├── terraform.tfvars          # Valeurs des variables (gitignored)
└── cloud-init-user.yml       # Configuration cloud-init pour resize automatique
```

## Sécurité

⚠️ **Important** : Le fichier `terraform.tfvars` contient des secrets et est dans `.gitignore`.
Ne jamais commiter les tokens API Proxmox dans Git.
