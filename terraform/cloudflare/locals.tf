# Site values (config/site.yaml): the Cloudflare account, the zone and the
# 1Password vault Terraform writes generated secrets to.
locals {
  site = yamldecode(file("${path.module}/../../config/site.yaml"))

  cloudflare_account_id = local.site.cloudflare.account_id
  domain                = local.site.domain

  # Zone IDs by domain name. Add a line per zone you manage here.
  zone_ids = {
    (local.site.domain) = local.site.cloudflare.zone_id
  }
}

data "onepassword_vault" "infrastructure" {
  name = local.site.onepassword.vault
}
