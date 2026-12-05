---
name: server-iac
description:
  Build or change a self-hosted server described as code in the
  server-iac-example layout (Proxmox guests by Terraform, configuration by
  Ansible, K3s apps by Argo CD, secrets from 1Password, Gatus and Prometheus
  alerts, restic backups, an agents VM with a Unix user per role and a
  Fleetlayer node each). Use when asked to set up a Proxmox host from this
  repository, add a service, guest or agent role, add a secret, a health check
  or a backup, or fix something on such a server.
---

# A server described as code

The repository is the server. Everything on it comes from one of three tools,
and a fix goes into the tool's files, never onto the machine by hand:

| Layer                                | Files                                              | Apply with                                                                |
| ------------------------------------ | -------------------------------------------------- | ------------------------------------------------------------------------- |
| Guests, tailnet policy, DNS, buckets | `terraform/<module>/`                              | `./terraform/run_terraform.sh <module> plan`, then `apply`                |
| Software on the host and guests      | `ansible/playbooks/`, `ansible/roles/`             | `./scripts/ansible/<playbook>.sh`                                         |
| Everything in K3s                    | `k3s/apps/<name>/`, `k3s/resources/<name>-config/` | commit and push (`./scripts/deploy_argocd.sh "<message>"`); Argo CD syncs |

Read the repository's `AGENTS.md` first. To build a new server, follow
`docs/guides/` in order and pass each guide's check before the next.

## Rules that catch agents out

- **Settings come from `config/`.** `site.yaml` and `network.yaml` are read by
  Terraform and Ansible; Kubernetes manifests repeat some values literally
  (`VARIABLES.md` says where). Never invent a hostname or address.
- **Secrets.** Add the item and its fields to `config/onepassword-items.yaml`,
  run `scripts/setup/onepassword-items.sh create`, reference it (`op://` in
  Ansible or `.envrc`, an `ExternalSecret` in K3s), and tell the person which
  item and field to fill in. Never print a value, never ask for one in chat.
  `scripts/setup/onepassword-items.sh check` lists what's missing.
- **Validate before committing:** `./scripts/validate/all.sh`, and fix every
  problem it shows. The git hooks (`mise install && lefthook install`) format
  what you commit; nothing fails on formatting. **Plan before apply,** and read
  the plan: a replaced guest loses its disk.
- **Everything in the background gets a check in the same change:** a Gatus
  health check for a service, a heartbeat for a CronJob or timer (pushed only
  after the job's work succeeded), in `k3s/apps/gatus/values.yaml`.
- **Agent roles are Unix users.** A new role is a user in `agents_vm_agents`,
  its Tailscale SSH login, its Fleetlayer access rules, its node
  (`scripts/setup/fleetlayer-node-enrol.sh agents-<name>`) and its heartbeat:
  `docs/guides/11-adding-things.md`. Nothing is configured per session.
- **Ask the person once,** for everything only they can do: accounts, device
  approvals, pasting tokens, signing in Claude Code for a new user.

## Looking around

Reading the live state is fine; changing it by hand isn't.

```bash
ssh root@<hosts.k3s> 'argocd app list; kubectl get pods -A | grep -vE "Running|Completed"'
ssh root@<hosts.proxmox> 'pct list; qm list; zpool status -x'
ssh <user>@agents 'systemctl --user status herdr fleetlayer-node; fleetlayer status'
```

Gatus (`https://status.<home_domain>`) shows every check and heartbeat; alerts
go to the Matrix room `#infrastructure-alerts`.
