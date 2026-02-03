output "gitlab_vm_ip" {
  description = "Adresse IP dynamique de la VM GitLab"
  value       = proxmox_vm_qemu.gitlab.default_ipv4_address
}

output "k3s_master_ip" {
  description = "Adresse IP dynamique du K3S Master"
  value       = proxmox_vm_qemu.k3s_master.default_ipv4_address
}

output "k3s_client1_ip" {
  description = "Adresse IP dynamique du K3S Client 1"
  value       = proxmox_vm_qemu.k3s_client1.default_ipv4_address
}

output "k3s_client2_ip" {
  description = "Adresse IP dynamique du K3S Client 2"
  value       = proxmox_vm_qemu.k3s_client2.default_ipv4_address
}

output "vm_names" {
  description = "Noms des VMs créées"
  value = {
    gitlab   = proxmox_vm_qemu.gitlab.name
    master   = proxmox_vm_qemu.k3s_master.name
    client1  = proxmox_vm_qemu.k3s_client1.name
    client2  = proxmox_vm_qemu.k3s_client2.name
  }
}

# Sortie de toutes les informations réseau pour debug
output "vm_network_info" {
  description = "Informations réseau complètes des VMs"
  value = {
    gitlab = {
      name = proxmox_vm_qemu.gitlab.name
      ip   = proxmox_vm_qemu.gitlab.default_ipv4_address
      mac  = proxmox_vm_qemu.gitlab.network[0].macaddr
    }
    k3s_master = {
      name = proxmox_vm_qemu.k3s_master.name
      ip   = proxmox_vm_qemu.k3s_master.default_ipv4_address
      mac  = proxmox_vm_qemu.k3s_master.network[0].macaddr
    }
    k3s_client1 = {
      name = proxmox_vm_qemu.k3s_client1.name
      ip   = proxmox_vm_qemu.k3s_client1.default_ipv4_address
      mac  = proxmox_vm_qemu.k3s_client1.network[0].macaddr
    }
    k3s_client2 = {
      name = proxmox_vm_qemu.k3s_client2.name
      ip   = proxmox_vm_qemu.k3s_client2.default_ipv4_address
      mac  = proxmox_vm_qemu.k3s_client2.network[0].macaddr
    }
  }
}

# Output pour l'inventaire Ansible (chemin du fichier généré)
output "ansible_inventory_path" {
  description = "Chemin vers le fichier d'inventaire Ansible généré"
  value       = local_file.ansible_inventory.filename
}
