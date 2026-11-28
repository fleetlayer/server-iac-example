# 02. Secrets: every 1Password item, made up front

Builds: every item in the `infrastructure` vault that Terraform, Ansible and the
cluster read. Doing them all now means the rest of the guides run without
stopping to ask.

`config/onepassword-items.yaml` lists each item and field, and who supplies it:

- `generate`: a random value, made when the item is created (database passwords,
  the K3s token, Argo CD's admin password).
- `person:`: something only the person has or can make (API tokens from
  Tailscale, Cloudflare, Backblaze and 1Password, the Proxmox root password).
- `value:`: a fixed, non-secret value (a username).
- `terraform`: written later by a Terraform module.

## 1. Create the items

```bash
./scripts/setup/onepassword-items.sh create
```

It creates every missing item, fills the generated fields, puts `REPLACE_ME` in
the person's fields, and then lists each field still to fill in, with where to
get it. It never prints a value.

## 2. What the agent can fill in itself

- `ssh-key-argo`: a deploy key for your copy of the repository.

  ```bash
  ssh-keygen -t ed25519 -N "" -C argocd -f /tmp/argo
  op item edit ssh-key-argo --vault infrastructure "private key=$(cat /tmp/argo)"
  gh repo deploy-key add /tmp/argo.pub --repo <you>/homelab --title argocd   # read-only
  rm /tmp/argo /tmp/argo.pub
  ```

- `argocd-ssh-known-hosts`: `ssh-keyscan github.com` (or your git host) into the
  `known_hosts` field.
- `ssh-key-you`: the public key the person logs in with (`~/.ssh/id_ed25519.pub`
  on the workstation).
- `pve-exporter-token`: made on the host in guide 04, once you can SSH in.

## 3. What the person fills in

**Person:** open the `infrastructure` vault: the new items are at the top. For
each field the script listed, click Edit and paste. In one sitting:

| Item                                                       | Where to get it                                                                                                                    |
| ---------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------- |
| `proxmox-root` / password                                  | the root password you set installing Proxmox                                                                                       |
| `cloudflare-terraform`                                     | Cloudflare › My Profile › API Tokens: Zone DNS edit and Cloudflare Tunnel edit, on your zone                                       |
| `cloudflare-api-token`                                     | a second token with Zone DNS edit only (cert-manager), and your Cloudflare email                                                   |
| `backblaze-master-key`                                     | B2 › Application Keys: a key that can create buckets and keys                                                                      |
| `backblaze-terraform-state`                                | the key limited to the state bucket (guide 01)                                                                                     |
| `tailscale-terraform-oauth-v2`                             | Tailscale › Settings › OAuth clients: scopes policy file, DNS, devices and OAuth keys (write)                                      |
| `tailscale-host-oauth`, `tailscale-exit-node-oauth`        | two more OAuth clients: auth keys (write), tag `tag:infra` (after guide 03 has created the tag)                                    |
| `1password-connect-server-credentials`, `...-access-token` | 1Password › Developer › Connect servers: a server with read access to the vault; paste the credentials file's contents and a token |
| `1password-service-account`                                | 1Password › Developer › Service accounts: read access to the `infrastructure` vault                                                |
| `op-service-account-agents-vm`                             | another service account, read access to the `agents` vault only                                                                    |

`backblaze-restic-credentials` is filled from Terraform's output in guide 08,
and `fleetlayer-token-audit-check` in guide 10.

## Check

```bash
./scripts/setup/onepassword-items.sh check
```

Before guide 03 it may still list `tailscale-host-oauth`,
`tailscale-exit-node-oauth` (their tag doesn't exist yet), `pve-exporter-token`,
`backblaze-restic-credentials` and `fleetlayer-token-audit-check`. Nothing else.

Next: [03. Tailscale](03-tailscale.md).
