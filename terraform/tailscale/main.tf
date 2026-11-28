# Tailscale tailnet configuration: ACLs, DNS and device tags
locals {
  site    = yamldecode(file("${path.module}/../../config/site.yaml"))
  network = yamldecode(file("${path.module}/../../config/network.yaml")).networks
}

resource "tailscale_acl" "main" {
  acl = file("${path.module}/acl.json")
}

resource "tailscale_dns_preferences" "main" {
  magic_dns = true
}

# HTTPS certificates for *.<tailnet>.ts.net names: the k3s operator's Ingresses
# serve with them
resource "tailscale_tailnet_settings" "main" {
  https_enabled = true
}

# Split DNS: send queries for the internal domain to your LAN resolver
resource "tailscale_dns_split_nameservers" "home" {
  domain      = local.site.home_domain
  nameservers = [local.network.main.hosts.dns]
}

resource "tailscale_dns_search_paths" "main" {
  search_paths = [local.site.home_domain]
}

# Tag the Proxmox host so its advertised routes and exit node are auto-approved.
# The host joins already tagged (its OAuth client makes tag:infra keys); this
# keeps the tag if someone edits it in the admin console. Empty until the host
# has joined: the first apply, before it exists, skips it.
resource "tailscale_device_tags" "pve" {
  count     = var.pve_device_id == "" ? 0 : 1
  device_id = var.pve_device_id
  tags      = ["tag:infra"]
}
