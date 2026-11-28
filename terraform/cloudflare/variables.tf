variable "cloudflare_api_token" {
  description = "Cloudflare API token with DNS and Tunnel edit rights (1Password: infrastructure/cloudflare-terraform)"
  type        = string
  sensitive   = true
}
