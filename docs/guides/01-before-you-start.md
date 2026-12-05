# 01. Before you start: your copy, the accounts, the settings

Builds: your own private copy of this repository, the accounts everything else
uses, and `config/site.yaml` filled in.

## 1. Your own copy

Argo CD deploys from git, and your copy will hold your domain and addresses, so
it has to be yours and private. Use this repository as a template (GitHub's "Use
this template", or clone it and push to a new private repository). Not a fork: a
fork of a public repository can't be private.

```bash
gh repo create <you>/homelab --private --template fleetlayer/server-iac-example --clone
cd homelab
```

Any git server the cluster can reach over SSH works (GitHub, GitLab, a Gitea of
your own).

## 2. Tools on the workstation

```bash
./scripts/setup/dev.sh        # terraform, ansible, helm, yq, kubeconform, linters...
mise install && lefthook install   # the lint tools at pinned versions, and the git hooks
```

The hooks format what you commit and scan it for secrets;
[mise](https://mise.jdx.dev) installs the tools they and
`./scripts/validate/all.sh` use.

Also needed: the 1Password CLI (`op`), signed in (`op whoami`), and `direnv`.

## 3. Accounts

**Person:** create these, or note the ones you already have. Each is free or
nearly free at this size.

| Account      | What for                                                                                         |
| ------------ | ------------------------------------------------------------------------------------------------ |
| Tailscale    | the private network (free for personal use)                                                      |
| 1Password    | every secret; a vault named `infrastructure` (or set `onepassword.vault`) and one named `agents` |
| Backblaze B2 | offsite backups and Terraform state                                                              |
| Cloudflare   | your domain's DNS (DNS-01 certificates) and one tunnel for webhooks                              |
| Anthropic    | Claude Code on the agents VM (a Claude subscription, or an API key)                              |

A domain on Cloudflare is needed for the certificates. Everything internal lives
under a subdomain of it (`home.example.com`), which never gets public DNS
records.

## 4. The settings

Edit `config/site.yaml` and `config/network.yaml`.
[VARIABLES.md](../../VARIABLES.md) explains every value. The ones to decide now:

- `domain` and `home_domain`.
- `networks.main`: your LAN's subnet and gateway, and free addresses for the
  host, the K3s container, MetalLB's pool and the agents VM. Pick addresses
  outside your router's DHCP range.
- `owner.unix_user` and `owner.email`.
- `git.repo_url`: your copy's SSH URL.
- `backblaze.bucket_name` and `terraform_state`: bucket names are global, so
  pick your own.
- `cloudflare.account_id` and `zone_id`: on your domain's overview page in
  Cloudflare (right-hand column).

Then replace the same values where Kubernetes manifests repeat them:

```bash
scripts/rename-site.sh <home_domain> <domain> <git_repo_url> [tailnet]
```

Also edit the four `terraform/*/backend.tf` files to match `terraform_state`
(backend blocks can't read variables).

## 5. The Terraform state bucket

**Person:** in Backblaze, create a private bucket named as
`terraform_state.bucket` (keep all versions), and an application key limited to
it. Note the bucket's S3 endpoint (Bucket details:
`s3.<region>.backblazeb2.com`) and set `terraform_state.endpoint` and `region`
to match.

The key goes into 1Password in guide 04.

## Check

```bash
./scripts/validate/all.sh                       # passes
grep -rn "example.com\|example-org" k3s/ terraform/ ansible/ config/ | head   # nothing left of the placeholders you replaced
git push                                        # your copy has your settings
```

Next: [02. The Proxmox host](02-proxmox-host.md).
