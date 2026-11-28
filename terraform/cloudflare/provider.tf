provider "cloudflare" {
  api_token = var.cloudflare_api_token
}

# Uses OP_SERVICE_ACCOUNT_TOKEN, or the 1Password app integration for OP_ACCOUNT
provider "onepassword" {}
