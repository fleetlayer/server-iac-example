# Terraform state

Every module keeps its state in one Backblaze B2 bucket, through B2's S3 API:

```
<terraform_state.bucket>/
├── backblaze/terraform.tfstate
├── cloudflare/terraform.tfstate
├── proxmox/terraform.tfstate
└── tailscale/terraform.tfstate
```

The bucket is the one thing made by hand, because Terraform needs it before it
can run: in Backblaze, create a private bucket with "Keep all versions" (the
default lifecycle), and an application key limited to that bucket. The key goes
in the `backblaze-terraform-state` item; each module's `.envrc` reads it into
`AWS_ACCESS_KEY_ID`/`AWS_SECRET_ACCESS_KEY`.

Each module's `backend.tf` names the bucket, region and endpoint (backend blocks
can't read variables, so they repeat `config/site.yaml`'s `terraform_state`:
change all four together). B2's region is in the bucket's endpoint
(`s3.us-west-004.backblazeb2.com` → `us-west-004`).

There's no state locking (B2 has no DynamoDB). One person, or one infrastructure
agent, applies at a time.

## Restoring an earlier version

B2 keeps every version of each state file. List and download one with the AWS
CLI against B2's endpoint:

```bash
cd terraform/proxmox && eval "$(direnv export bash)"
aws s3api list-object-versions --endpoint-url https://s3.us-west-004.backblazeb2.com \
  --bucket example-terraform-state --prefix proxmox/terraform.tfstate
aws s3api get-object --endpoint-url https://s3.us-west-004.backblazeb2.com \
  --bucket example-terraform-state --key proxmox/terraform.tfstate --version-id <id> restored.tfstate
```

Check it with `terraform show restored.tfstate`, then push it with
`terraform state push restored.tfstate`.
