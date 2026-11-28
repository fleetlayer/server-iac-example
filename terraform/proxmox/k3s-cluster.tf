# Ubuntu 22.04 LXC template
resource "proxmox_virtual_environment_download_file" "ubuntu_22_04_lxc_template" {
  content_type        = "vztmpl"
  datastore_id        = "local"
  node_name           = local.node_name
  url                 = "http://download.proxmox.com/images/system/ubuntu-22.04-standard_22.04-1_amd64.tar.zst"
  overwrite           = true
  overwrite_unmanaged = true
}

# K3s in a privileged LXC container. Configured by ansible/playbooks/k3s_lxc.yml
# (LXC settings on the host, then K3s and Argo CD inside).
resource "proxmox_virtual_environment_container" "k3s_cluster" {
  tags = ["iac", "k3s", "kubernetes"]

  node_name = local.node_name
  vm_id     = var.k3s_container_id

  unprivileged = false # Privileged container required for Kubernetes

  cpu {
    cores = var.k3s_cores
    units = local.cpu_units.household
  }

  memory {
    dedicated = var.k3s_memory
    swap      = var.k3s_swap
  }

  network_interface {
    name        = "eth0"
    bridge      = "vmbr0"
    mac_address = yamldecode(file("../../config/network.yaml")).devices.k3s.mac
    enabled     = true
    firewall    = false
  }

  initialization {
    hostname = "k3s-cluster"

    ip_config {
      ipv4 {
        address = "${module.network.main.hosts.k3s}/24"
        gateway = module.network.main.gateway
      }
    }

    dns {
      # The router's DNS: a resolver that runs inside K3s can't serve K3s itself
      servers = [module.network.main.gateway]
    }

    user_account {
      keys = [var.user_ssh_public_key]
    }
  }

  disk {
    datastore_id = local.datastore
    size         = var.k3s_root_disk_size
  }

  # K3s state and container images on host datasets, so the root disk stays
  # small and a rebuilt container keeps them
  mount_point {
    path      = "/var/lib/rancher/k3s"
    volume    = "/mnt/rpool/k3s/config"
    shared    = false
    backup    = false
    read_only = false
  }

  mount_point {
    path      = "/var/lib/rancher/k3s/agent/containerd"
    volume    = "/mnt/rpool/k3s/containerd"
    shared    = false
    backup    = false
    read_only = false
  }

  # Persistent volumes (local-path / openebs-zfs) and backup staging
  mount_point {
    path      = "/mnt/rpool-storage"
    volume    = "/mnt/rpool/k3s/storage"
    shared    = false
    backup    = false
    read_only = false
  }

  mount_point {
    path      = "/mnt/backups"
    volume    = "/mnt/tank/backups"
    shared    = false
    backup    = false
    read_only = false
  }

  features {
    keyctl  = true
    nesting = true
  }

  # Advanced LXC configuration (apparmor, cgroup devices) is handled by Ansible

  operating_system {
    template_file_id = proxmox_virtual_environment_download_file.ubuntu_22_04_lxc_template.id
    type             = "ubuntu"
  }

  startup {
    order      = 1
    up_delay   = 30
    down_delay = 60
  }

  start_on_boot = true
  protection    = false

  lifecycle {
    ignore_changes = [
      started,
      description,
      initialization, # SSH keys shouldn't force replacement
    ]
  }
}
