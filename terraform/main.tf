terraform {
  required_providers {
    proxmox = {
      source  = "telmate/proxmox"
      version = "3.0.2-rc04"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.4"
    }
    null = {
      source  = "hashicorp/null"
      version = "~> 3.2"
    }
  }
}

provider "proxmox" {
  pm_api_url          = var.proxmox_api_url
  pm_tls_insecure     = true
  pm_api_token_id     = var.proxmox_api_token_id
  pm_api_token_secret = var.proxmox_api_token_secret
}

# ---------------------------- 
# GitLab VM - Configuration ultra-optimisée
# - 2GB RAM, 2 vCPU pour GitLab CE + Registry Docker + Runner
# - Runner configuré en mode mono-tâche, sans tags (accepte tous les jobs)
# - Registry Docker intégré pour les images CI/CD
# ---------------------------- 
resource "proxmox_vm_qemu" "gitlab" {
  name        = "gitlab-vm"
  target_node = var.proxmox_node
  clone       = "vm-debian-template"
  full_clone  = false
  
  agent   = 1
  os_type = "cloud-init"
  onboot  = true
  
  # Cloud-init configuration
  ciuser     = "toto"
  cipassword = "toto"
  sshkeys    = file("/home/id00l/.ssh/id_rsa.pub")
  ipconfig0  = "ip=dhcp"
  nameserver = "8.8.8.8"
  
  cpu {
    cores   = 2
    sockets = 2
    type    = "kvm64"
  }
  
  memory = 12288
  
  # Must match template settings
  scsihw = "virtio-scsi-single"
  
  # Main disk - this references the cloned disk
  disk {
    slot     = "scsi0"
    size     = "100G"  # Large disk for GitLab + Registry + Docker images
    type     = "disk"
    storage  = "local-lvm"  # Same as template
    iothread = true      # Same as template
    discard  = true      # Enable TRIM for better performance
  }
  
  # Cloud-init drive
  disk {
    slot    = "ide2"
    type    = "cloudinit"
    storage = var.storage_name
  }
  
  network {
    id     = 0
    model  = "virtio"
    bridge = "vmbr0"
  }
  
  # Boot configuration - matches template
  boot    = "order=scsi0"
  
  lifecycle {
    ignore_changes = [
      network,
    ]
  }
}

# ---------------------------- 
# K3S Master
# ---------------------------- 
resource "proxmox_vm_qemu" "k3s_master" {
  name        = "k3s-master"
  target_node = var.proxmox_node
  clone       = "vm-debian-template"
  full_clone  = false
  
  agent   = 1
  os_type = "cloud-init"
  onboot  = true
  
  ciuser     = "toto"
  cipassword = "toto"
  sshkeys    = file("/home/id00l/.ssh/id_rsa.pub")
  ipconfig0  = "ip=dhcp"
  nameserver = "8.8.8.8"
  
  cpu {
    cores   = 2
    sockets = 1
    type    = "kvm64"
  }
  
  memory = 4096
  scsihw = "virtio-scsi-single"
  
  disk {
    slot     = "scsi0"
    size     = "100G"
    type     = "disk"
    storage  = "local-lvm"
    iothread = true
  }
  
  disk {
    slot    = "ide2"
    type    = "cloudinit"
    storage = var.storage_name
  }
  
  network {
    id     = 0
    model  = "virtio"
    bridge = "vmbr0"
  }
  
  boot = "order=scsi0"
  
  lifecycle {
    ignore_changes = [
      network,
    ]
  }
}

# ---------------------------- 
# K3S Client 1
# ---------------------------- 
resource "proxmox_vm_qemu" "k3s_client1" {
  name        = "k3s-client1"
  target_node = var.proxmox_node
  clone       = "vm-debian-template"
  full_clone  = false
  
  agent   = 1
  os_type = "cloud-init"
  onboot  = true
  
  ciuser     = "toto"
  cipassword = "toto"
  sshkeys    = file("/home/id00l/.ssh/id_rsa.pub")
  ipconfig0  = "ip=dhcp"
  nameserver = "8.8.8.8"
  
  cpu {
    cores   = 2
    sockets = 1
    type    = "kvm64"
  }
  
  memory = 2048
  scsihw = "virtio-scsi-single"
  
  disk {
    slot     = "scsi0"
    size     = "100G"
    type     = "disk"
    storage  = "local-lvm"
    iothread = true
  }
  
  disk {
    slot    = "ide2"
    type    = "cloudinit"
    storage = var.storage_name
  }
  
  network {
    id     = 0
    model  = "virtio"
    bridge = "vmbr0"
  }
  
  boot = "order=scsi0"
  
  lifecycle {
    ignore_changes = [
      network,
    ]
  }
}

# ---------------------------- 
# K3S Client 2
# ---------------------------- 
resource "proxmox_vm_qemu" "k3s_client2" {
  name        = "k3s-client2"
  target_node = var.proxmox_node
  clone       = "vm-debian-template"
  full_clone  = false
  
  agent   = 1
  os_type = "cloud-init"
  onboot  = true
  
  ciuser     = "toto"
  cipassword = "toto"
  sshkeys    = file("/home/id00l/.ssh/id_rsa.pub")
  ipconfig0  = "ip=dhcp"
  nameserver = "8.8.8.8"
  
  cpu {
    cores   = 2
    sockets = 1
    type    = "kvm64"
  }
  
  memory = 2048
  scsihw = "virtio-scsi-single"
  
  disk {
    slot     = "scsi0"
    size     = "100G"
    type     = "disk"
    storage  = "local-lvm"
    iothread = true
  }
  
  disk {
    slot    = "ide2"
    type    = "cloudinit"
    storage = var.storage_name
  }
  
  network {
    id     = 0
    model  = "virtio"
    bridge = "vmbr0"
  }
  
  boot = "order=scsi0"
  
  lifecycle {
    ignore_changes = [
      network,
    ]
  }
}

# ---------------------------- 
# Ansible Inventory
# ---------------------------- 
resource "local_file" "ansible_inventory" {
  filename = "${path.module}/../ansible/inventory.ini"
  content  = <<-EOT
    # Auto-generated by Terraform on ${timestamp()}
    
    [all:vars]
    ansible_user=toto
    ansible_ssh_private_key_file=/home/id00l/.ssh/id_rsa
    ansible_become=yes
    ansible_become_method=sudo
    ansible_become_password=toto
    ansible_python_interpreter=/usr/bin/python3
    ansible_ssh_common_args='-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null'
    
    [gitlab]
    gitlab-vm ansible_host=${proxmox_vm_qemu.gitlab.default_ipv4_address}
    
    [k3s_master]
    k3s-master ansible_host=${proxmox_vm_qemu.k3s_master.default_ipv4_address}
    
    [k3s_clients]
    k3s-client1 ansible_host=${proxmox_vm_qemu.k3s_client1.default_ipv4_address}
    k3s-client2 ansible_host=${proxmox_vm_qemu.k3s_client2.default_ipv4_address}
    
    [k3s:children]
    k3s_master
    k3s_clients
    
    [infrastructure:children]
    gitlab
    k3s
  EOT
  
  # Vérification de la connectivité SSH avant d'exécuter Ansible
  provisioner "local-exec" {
    command = "sleep 60 && for host in ${proxmox_vm_qemu.gitlab.default_ipv4_address} ${proxmox_vm_qemu.k3s_master.default_ipv4_address} ${proxmox_vm_qemu.k3s_client1.default_ipv4_address} ${proxmox_vm_qemu.k3s_client2.default_ipv4_address}; do until ssh -o StrictHostKeyChecking=no -o ConnectTimeout=5 toto@$host 'echo SSH OK'; do echo 'Waiting for SSH on '$host; sleep 5; done; done"
    when = create
  }

  # Lance le playbook Ansible après la création de l'inventaire
  provisioner "local-exec" {
    command = "cd ${path.module}/../ansible && ansible-playbook -i inventory.ini site.yml --timeout=300 -v"
    when = create
  }
  
  # Attendre que les VMs soient prêtes avant d'exécuter Ansible
  depends_on = [
    proxmox_vm_qemu.gitlab,
    proxmox_vm_qemu.k3s_master,
    proxmox_vm_qemu.k3s_client1,
    proxmox_vm_qemu.k3s_client2
  ]
}