provider "tailscale" {
  oauth_client_id     = var.tailscale_oauth_client_id
  oauth_client_secret = var.tailscale_oauth_client_secret
}

# Uses OP_SERVICE_ACCOUNT_TOKEN, or the 1Password app integration for OP_ACCOUNT
provider "onepassword" {}
