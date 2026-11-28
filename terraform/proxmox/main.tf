terraform {
  required_version = ">= 1.0.0"
  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.91"
    }
    null = {
      source  = "hashicorp/null"
      version = "~> 3.2"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

locals {
  site      = yamldecode(file("../../config/site.yaml"))
  node_name = local.site.proxmox.node_name
  datastore = local.site.proxmox.datastore

  # CPU weights (cpuunits) for when the host's CPUs are all busy: guests with a
  # higher weight get proportionally more time. A weight change applies live.
  cpu_units = {
    priority   = 1024
    household  = 256
    background = 100
  }
}

module "network" {
  source   = "../modules/network"
  networks = yamldecode(file("../../config/network.yaml")).networks
}

# Debian 13 LXC template
resource "proxmox_virtual_environment_download_file" "debian_13_ct" {
  content_type        = "vztmpl"
  datastore_id        = "local"
  node_name           = local.node_name
  url                 = "http://download.proxmox.com/images/system/debian-13-standard_13.1-2_amd64.tar.zst"
  overwrite           = true
  overwrite_unmanaged = true
}

# Debian 13 cloud image for VMs. Pin a release: a moving "latest" would change
# the disk source and force VMs to be replaced. Take the checksum from the
# release's SHA512SUMS file.
resource "proxmox_virtual_environment_download_file" "debian_13_cloud_image" {
  node_name          = local.node_name
  datastore_id       = "local"
  content_type       = "iso"
  url                = "https://cloud.debian.org/images/cloud/trixie/20261116-2664/debian-13-genericcloud-amd64-20261116-2664.qcow2"
  file_name          = "debian-13-genericcloud-amd64.img"
  checksum           = "37cb32b320820417eb04b335afcf489bfb4cecce4a957190d09cb2bffbe02b56a1cadd62d78c6ead92aa7839d5ea65e4260f994bbb4b54490df59fdf11ee1d97"
  checksum_algorithm = "sha512"
}

provider "proxmox" {
  endpoint = "https://${module.network.main.hosts.proxmox}:8006"
  username = var.proxmox_username
  password = var.proxmox_password

  insecure = true

  # Snippet uploads (cloud-init vendor data) go over SSH, not the API
  ssh {
    agent    = true
    username = "root"
    node {
      name    = local.node_name
      address = module.network.main.hosts.proxmox
    }
  }
}
