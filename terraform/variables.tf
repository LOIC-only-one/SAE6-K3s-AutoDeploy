variable "proxmox_api_url" {
  description = "URL de l'API Proxmox"
  type        = string
  default     = "https://pve.maurer.local:8006/api2/json"
}

variable "proxmox_host" {
  description = "Hostname ou IP du serveur Proxmox pour SSH"
  type        = string
  default     = "pve.maurer.local"
}

# Variables pour authentification par token API (Option 1 - Recommandée)
variable "proxmox_api_token_id" {
  description = "Token ID Proxmox (format: user@pam!tokenname)"
  type        = string
  sensitive   = true
  default     = ""
}

variable "proxmox_api_token_secret" {
  description = "Token Secret Proxmox"
  type        = string
  sensitive   = true
  default     = ""
}

# Variables pour authentification par user/password (Option 2)
variable "proxmox_user" {
  description = "Utilisateur Proxmox (format: user@pam)"
  type        = string
  sensitive   = true
  default     = ""
}

variable "proxmox_password" {
  description = "Mot de passe Proxmox"
  type        = string
  sensitive   = true
  default     = ""
}

variable "proxmox_node" {
  description = "Nom du noeud Proxmox"
  type        = string
  default     = "pve"
}

variable "template_name" {
  description = "Nom du template à cloner"
  type        = string
  default     = "ubuntu-cloud-template"
}

variable "storage_name" {
  description = "Nom du storage Proxmox"
  type        = string
  default     = "local-lvm"
}
