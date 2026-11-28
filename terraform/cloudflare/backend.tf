# State in a Backblaze B2 bucket through its S3 API (docs/skills/terraform-state.md):
# offsite from the start, versioned, and it exists before anything here does.
# Backend blocks can't read variables: these repeat config/site.yaml's
# terraform_state (scripts/rename-site.sh doesn't touch them; edit all four).
# Credentials: AWS_ACCESS_KEY_ID / AWS_SECRET_ACCESS_KEY from .envrc.
terraform {
  backend "s3" {
    bucket = "example-terraform-state"
    key    = "cloudflare/terraform.tfstate"
    region = "us-west-004"

    endpoints = {
      s3 = "https://s3.us-west-004.backblazeb2.com"
    }
    skip_credentials_validation = true
    skip_metadata_api_check     = true
    skip_region_validation      = true
    skip_requesting_account_id  = true
    skip_s3_checksum            = true
  }
}
