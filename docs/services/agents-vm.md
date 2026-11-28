# Agents VM

A Debian VM for coding agents (Claude Code or similar), built so that each agent
role runs as its **own Unix user**. A user can't read another's home, so one
agent's credentials, transcripts and working files stay out of the others'
reach, and an agent that reads untrusted input (email, public submissions) holds
nothing worth stealing.

- **VM:** `terraform/proxmox/agents-vm.tf` (Debian cloud image, cloud-init
  installs the QEMU guest agent).
- **Config:** `ansible/playbooks/agents.yml` → `roles/common`,
  `roles/security_updates`, `roles/agents_vm`. Run
  `./scripts/ansible/agents.sh`.

## Users

| User               | Who                | Gets                                                                  |
| ------------------ | ------------------ | --------------------------------------------------------------------- |
| `you` (site.owner) | you, interactively | Claude Code, Node, the agents vault's 1Password token                 |
| `triage`           | an agent           | Claude Code, its instructions; **no** secrets (reads untrusted input) |
| `worker`           | an agent           | Claude Code, its instructions, the agents vault's token               |

Agents are declared in `agents_vm_agents` (`roles/agents_vm/defaults/main.yml`):
name, purpose, working directory, whether it gets a 1Password token, and which
of its own systemd user services must always run. Adding an agent is one entry
there, plus its Tailscale SSH login in `terraform/tailscale/acl.json` and, if it
uses Fleetlayer, its limits in
`k3s/resources/fleetlayer-config/acl-configmap.yaml`.

Every user has linger enabled, so its user services run with nobody logged in,
and a private (0700) home.

Every user also runs a herdr server (`tasks/herdr.yml`, a user service: attach
from your laptop with `herdr machine add <user>@agents`) and, once
`agents_vm_fleetlayer_enabled` is on, a Fleetlayer node of its own
(`tasks/fleetlayer.yml`): `agents` for you, `agents-<user>` for each agent,
which is what the access policy matches.

## Access

Tailscale SSH only: the VM joins the tailnet as `tag:agents` with an OAuth
client that can mint keys for that tag alone
(`terraform/tailscale/oauth_clients.tf`). `tag:agents` may reach only
`tag:k8s:443` (tailnet Ingresses).

## Secrets

The VM never sees the `infrastructure` vault. It gets a service account token
scoped to the `agents` vault, installed only for the users with `op_token`.

## Monitoring

- Node exporter with the systemd collector (job `agents-vm` in
  `k3s/apps/kube-prometheus-stack/values.yaml`).
- `agents-vm-user-units-metrics` (every minute) reports each user's own must-run
  services through the textfile collector, since node exporter only sees system
  units.
- Alerts: `k3s/resources/monitoring/agents-vm-alerts.yaml` (down, report stale,
  user unit down, unit failed or crash-looping, low disk, low memory).
