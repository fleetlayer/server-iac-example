# Example tunnel: Fleetlayer's webhooks (docs/services/fleetlayer.md). One public hostname on a
# Cloudflare Tunnel, served by cloudflared in k3s (k3s/resources/fleetlayer-config).
# Only ^/hooks/ and /healthz reach the control plane, and only its hooks port (7601),
# which serves nothing but POST /hooks/<id>/<secret> and /healthz (Gatus checks it).
# Everything else, on any hostname, gets a 404 from Cloudflare's edge. Its private
# port (7600) is home network only and never behind Cloudflare. No Cloudflare
# Access: webhook senders can't sign in, and each endpoint's URL carries its own
# secret.
locals {
  fleetlayer_hooks_hostname = "fleetlayer-hooks.${local.domain}"
}

resource "cloudflare_zero_trust_tunnel_cloudflared" "fleetlayer_hooks" {
  account_id = local.cloudflare_account_id
  name       = "fleetlayer-hooks"
  config_src = "cloudflare"
}

resource "cloudflare_zero_trust_tunnel_cloudflared_config" "fleetlayer_hooks" {
  account_id = local.cloudflare_account_id
  tunnel_id  = cloudflare_zero_trust_tunnel_cloudflared.fleetlayer_hooks.id

  config = {
    ingress = [
      {
        hostname = local.fleetlayer_hooks_hostname
        path     = "^/(hooks/|healthz$)"
        service  = "http://fleetlayer-hooks.fleetlayer.svc.cluster.local:7601"
      },
      {
        service = "http_status:404"
      },
    ]
  }
}

resource "cloudflare_dns_record" "fleetlayer_hooks" {
  zone_id = local.zone_ids[local.domain]
  name    = local.fleetlayer_hooks_hostname
  type    = "CNAME"
  content = "${cloudflare_zero_trust_tunnel_cloudflared.fleetlayer_hooks.id}.cfargotunnel.com"
  ttl     = 1
  proxied = true
  comment = "Fleetlayer webhooks (Cloudflare Tunnel fleetlayer-hooks)"
}

data "cloudflare_zero_trust_tunnel_cloudflared_token" "fleetlayer_hooks" {
  account_id = local.cloudflare_account_id
  tunnel_id  = cloudflare_zero_trust_tunnel_cloudflared.fleetlayer_hooks.id
}

# cloudflared's TUNNEL_TOKEN, read by the ExternalSecret in
# k3s/resources/fleetlayer-config
resource "onepassword_item" "fleetlayer_hooks_tunnel" {
  vault    = data.onepassword_vault.infrastructure.uuid
  title    = "cloudflare-tunnel-fleetlayer-hooks"
  category = "password"
  password = data.cloudflare_zero_trust_tunnel_cloudflared_token.fleetlayer_hooks.token
  section {
    label = "tunnel"
    field {
      label = "hostname"
      type  = "STRING"
      value = local.fleetlayer_hooks_hostname
    }
    field {
      label = "tunnel_id"
      type  = "STRING"
      value = cloudflare_zero_trust_tunnel_cloudflared.fleetlayer_hooks.id
    }
  }
  note_value = "Managed by terraform/cloudflare (fleetlayer_tunnel.tf). cloudflared's tunnel token for Fleetlayer's webhooks."
}
