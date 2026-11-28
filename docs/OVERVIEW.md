# Overview

```
                       ┌───────────────────── Proxmox host (pve, 10.0.0.10) ─────────────────────┐
 tailnet ── Tailscale ─┤ subnet router + exit node, node_exporter, pve_exporter, restic → B2       │
                       │                                                                          │
                       │  ┌─ LXC: k3s-cluster (10.0.0.11) ───────────────────────────────┐        │
 LAN ── 10.0.0.12 ─────┼──┤ Traefik (MetalLB VIP) → apps, *.home.example.com wildcard TLS │        │
                       │  │ Argo CD ← git (this repo)                                    │        │
                       │  │ Prometheus, Alertmanager → Matrix, Grafana, Loki,            │        │
                       │  │ Gatus, PostgreSQL, Synapse, Fleetlayer, External Secrets     │        │
                       │  └──────────────────────────────────────────────────────────────┘        │
                       │  ┌─ VM: agents (10.0.0.37) ─┐   ┌─ LXC: tailscale-exit-node (.31) ─┐      │
                       │  │ one Unix user per agent  │   │ example LXC                      │      │
                       │  └──────────────────────────┘   └──────────────────────────────────┘      │
                       └──────────────────────────────────────────────────────────────────────────┘
 Internet ── Cloudflare Tunnel ── cloudflared (in K3s) ── Fleetlayer webhooks only
```

## Layers

1. **Terraform** creates things with an API: Proxmox guests
   (`terraform/proxmox`), the tailnet's policy and OAuth clients
   (`terraform/tailscale`), DNS records and tunnels (`terraform/cloudflare`) and
   the offsite bucket (`terraform/backblaze`). Generated credentials go straight
   into 1Password (`onepassword_item`). State lives in a B2 bucket
   ([skills/terraform-state.md](skills/terraform-state.md)).
2. **Ansible** configures hosts: the Proxmox host (`playbooks/host.yml`), the
   K3s LXC and the Argo CD bootstrap (`playbooks/k3s_lxc.yml`), the agents VM
   (`roles/agents_vm`), backups (`roles/restic`), log shipping
   (`roles/promtail`) and unattended upgrades (`roles/security_updates`).
3. **Argo CD** reconciles the cluster from `k3s/`. Two ApplicationSets generate
   one Application per directory: `k3s/apps/*` are Helm charts
   (`application.yaml` names the chart, `values.yaml` holds its values) and
   `k3s/resources/*` are raw manifests or kustomizations. Automated sync with
   prune and self-heal, so git is the truth.
4. **Init containers and Jobs** do in-cluster provisioning (Matrix users, the
   alert bot's room) as PostSync hooks.

## Secrets

1Password is the only store. Ansible reads `ansible/secrets/*.yml` (references
only) through `op inject`; Terraform reads `.envrc` files through direnv; the
cluster reads through External Secrets backed by 1Password Connect. See
[skills/1password.md](skills/1password.md).

## Networking

- `config/network.yaml` holds every address: Terraform, the Ansible inventory
  and group_vars all read it.
- MetalLB announces LoadBalancer IPs from `10.0.0.12-20` over L2. Traefik takes
  `10.0.0.12`; `*.home.example.com` should resolve there on the LAN and over the
  tailnet (split DNS in `terraform/tailscale/main.tf`).
- cert-manager issues one wildcard certificate for `*.home.example.com` by
  Cloudflare DNS-01, and Reflector copies it to the namespaces that need it.
- The Tailscale operator serves tailnet-only Ingresses (tag `tag:k8s`).

## Monitoring and alerting

See [skills/monitoring.md](skills/monitoring.md). In short: Prometheus scrapes
the cluster, the Proxmox host and the agents VM; alert rules live in
`k3s/resources/monitoring/`; Alertmanager posts to Matrix
`#infrastructure-alerts`; scheduled jobs push heartbeats to Gatus, and a missed
heartbeat becomes an alert too.
