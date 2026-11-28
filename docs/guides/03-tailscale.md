# 03. Tailscale: the private network

Builds: the tailnet's access policy (`terraform/tailscale/acl.json`), its tags,
split DNS for `home_domain`, and two OAuth clients Terraform makes and stores in
1Password (one that can only add `tag:agents` devices, for the agents VM, and
one for the Kubernetes operator).

The tags, and who may reach what:

| Tag          | On                                        | May reach                                            |
| ------------ | ----------------------------------------- | ---------------------------------------------------- |
| `tag:infra`  | the Proxmox host, the exit node           | everything (they route the LAN)                      |
| `tag:agents` | the agents VM                             | only `tag:k8s:443`: the tailnet-only services in K3s |
| `tag:k8s`    | services the Tailscale operator publishes | nothing on its own                                   |

You (`group:admins`) reach everything, and SSH into the agents VM as yourself or
as any agent user without a browser check, because your laptop's herdr
reconnects to those users unattended. SSH into `tag:infra` machines asks you to
sign in again (`check`).

## 1. Fit the policy to you

In `terraform/tailscale/acl.json`: your email in `group:admins`, the agent
users' names in the `ssh` rule (they must match `agents_vm_agents` in
`ansible/roles/agents_vm/defaults/main.yml`), and either your family's emails in
`group:family` or the group removed.

## 2. Apply

Terraform writes the generated OAuth clients into 1Password, so run it with an
`op` sign-in that can write to the vault (your own), not a read-only service
account.

```bash
./terraform/run_terraform.sh tailscale init
./terraform/run_terraform.sh tailscale plan
./terraform/run_terraform.sh tailscale apply
```

Leave `pve_device_id` empty for now. After guide 04 the host has joined: put its
ID there (`tailscale status --json | jq -r .Self.ID` on the host) and apply
again, so its tag is managed too.

## 3. The OAuth clients only the person can make

**Person:** now that `tag:infra` exists, create the two OAuth clients guide 02
listed (`tailscale-host-oauth`, `tailscale-exit-node-oauth`): Tailscale ›
Settings › OAuth clients, scope "Auth keys" (write), tag `tag:infra`. Paste each
ID and secret into its item.

Also turn on **HTTPS certificates** and **MagicDNS** in the tailnet's DNS
settings, if they aren't already.

## Check

```bash
./terraform/run_terraform.sh tailscale plan          # "No changes."
op item get tailscale-agents-oauth --vault infrastructure >/dev/null && echo ok
op item get tailscale-operator-oauth --vault infrastructure >/dev/null && echo ok
./scripts/setup/onepassword-items.sh check           # only pve-exporter-token, backblaze-restic-credentials, fleetlayer-token-audit-check left
```

Next: [04. The Proxmox host](04-proxmox-host.md).
