terraform {
  required_providers {
    tailscale = {
      source  = "tailscale/tailscale"
      version = "0.30.0"
    }
    onepassword = {
      source  = "1Password/onepassword"
      version = "~> 3.4"
    }
  }
  required_version = ">= 1.0"
}
