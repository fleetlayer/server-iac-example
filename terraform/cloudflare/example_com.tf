# Example DNS records for the public zone (config/site.yaml `domain`).
# Replace with your own; these show the shape of a record in provider v5.

resource "cloudflare_dns_record" "apex" {
  zone_id = local.zone_ids[local.domain]
  name    = local.domain
  type    = "CNAME"
  content = "example-org.github.io" # e.g. a GitHub Pages site
  ttl     = 1
  proxied = true
}

resource "cloudflare_dns_record" "www" {
  zone_id = local.zone_ids[local.domain]
  name    = "www.${local.domain}"
  type    = "CNAME"
  content = "example-org.github.io"
  ttl     = 1
  proxied = true
}

# Not managed here: _acme-challenge.home TXT records. cert-manager
# (k3s/resources/cert-manager-config) creates and deletes them for DNS-01.
