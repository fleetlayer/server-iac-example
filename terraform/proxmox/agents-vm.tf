# The agents VM: a Debian VM where coding agents run, each agent role as its own
# Unix user. Configured by ansible/playbooks/agents.yml (scripts/ansible/agents.sh).
# Runbook: docs/services/agents-vm.md.

resource "proxmox_virtual_environment_file" "agents_vendor_data" {
  node_name    = local.node_name
  datastore_id = "local"
  content_type = "snippets"

  source_raw {
    file_name = "agents-vendor.yaml"
    data      = <<-EOT
      #cloud-config
      package_update: true
      packages:
        - qemu-guest-agent
      runcmd:
        - systemctl enable --now qemu-guest-agent
    EOT
  }
}

resource "proxmox_virtual_environment_vm" "agents" {
  name      = "agents"
  tags      = ["iac", "agents"]
  node_name = local.node_name
  vm_id     = var.agents_vm_id

  machine       = "q35"
  on_boot       = true
  scsi_hardware = "virtio-scsi-single"
  # A change that needs a restart (memory, cores) waits for a planned reboot:
  # if Terraform runs from inside this VM, a reboot mid-apply would kill it
  # with the state lock held
  reboot_after_update = false

  agent {
    enabled = true
  }

  cpu {
    cores = var.agents_cores
    type  = "host"
    units = local.cpu_units.priority
  }

  # floating = dedicated: the balloon device without ballooning, so free page
  # reporting hands memory the guest frees back to the host
  memory {
    dedicated = var.agents_memory
    floating  = var.agents_memory
  }

  disk {
    datastore_id = local.datastore
    file_id      = proxmox_virtual_environment_download_file.debian_13_cloud_image.id
    interface    = "scsi0"
    size         = var.agents_disk_size
    discard      = "on"
    iothread     = true
    ssd          = true
  }

  network_device {
    bridge      = "vmbr0"
    mac_address = yamldecode(file("../../config/network.yaml")).devices.agents.mac
    firewall    = false
  }

  operating_system {
    type = "l26"
  }

  serial_device {}

  initialization {
    datastore_id = local.datastore

    ip_config {
      ipv4 {
        address = "${module.network.main.hosts.agents}/24"
        gateway = module.network.main.gateway
      }
    }

    dns {
      servers = [module.network.main.hosts.dns]
    }

    user_account {
      username = "debian"
      keys     = [trimspace(var.user_ssh_public_key)]
    }

    vendor_data_file_id = proxmox_virtual_environment_file.agents_vendor_data.id
  }

  startup {
    order    = 20
    up_delay = 30
  }

  lifecycle {
    ignore_changes = [
      initialization[0].user_account, # SSH keys shouldn't force replacement
      initialization[0].vendor_data_file_id,
      disk[0].file_id, # Image only seeds the first boot
    ]
  }
}

output "agents_vm" {
  value = {
    vm_id = proxmox_virtual_environment_vm.agents.vm_id
    ip    = module.network.main.hosts.agents
  }
}
