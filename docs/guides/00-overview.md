# 00. Overview: what goes where

Read this once before starting. It builds nothing.

## The machines

```
Proxmox host (one physical machine)
├── LXC k3s-cluster      K3s, Argo CD, and everything Argo CD deploys:
│                        Traefik, MetalLB, cert-manager, External Secrets +
│                        1Password Connect, Prometheus, Grafana, Alertmanager,
│                        Loki, Gatus, PostgreSQL, Matrix Synapse, Fleetlayer's
│                        control plane, the Tailscale operator
├── VM  agents           AI agents: one Unix user per role (you, triage,
│                        worker), each with herdr, Claude Code and a
│                        Fleetlayer node
└── LXC tailscale-exit-node   an example of a small single-purpose container
```

Off the machine: a Tailscale tailnet (the private network), a 1Password vault
(every secret), a Backblaze B2 account (backups and Terraform state), a
Cloudflare zone (the public domain, DNS-01 certificates, and one tunnel that
lets webhooks reach Fleetlayer), and a git repository (your copy of this one,
which Argo CD reads).

## The layers

| Layer                                                    | Tool                                         | Runs from               | Changes when                         |
| -------------------------------------------------------- | -------------------------------------------- | ----------------------- | ------------------------------------ |
| Things with an API: guests, tailnet policy, DNS, buckets | Terraform (`terraform/`)                     | your workstation        | you add a guest, a DNS record, a tag |
| Software on the host and guests                          | Ansible (`ansible/`)                         | your workstation        | you change a playbook or role        |
| Everything in K3s                                        | Argo CD (`k3s/`)                             | the cluster, from git   | you push to `main`                   |
| Secrets                                                  | 1Password, read by `op` and External Secrets | wherever they're needed | you add an item                      |

"Your workstation" is wherever the agent building this runs: usually your
laptop, with the `op` CLI signed in. Terraform and Ansible reach the host over
the LAN or the tailnet.

## Why this shape

- **One Proxmox host, many guests.** A guest per purpose keeps a broken service
  from taking the rest with it, and a guest can be rebuilt from code in minutes.
- **K3s in one container, apps from git.** Every app is a folder under `k3s/`;
  Argo CD applies it and undoes hand changes. Adding a service is a commit.
- **Agents in a VM, not a container**, so they get a real init system, user
  services and a kernel boundary from the cluster, and **a Unix user per role**,
  because that's the only boundary the machine enforces between agents: every
  process of a user can read what any of its agents holds.
- **Tailscale instead of open ports.** Nothing listens on the internet except
  the one Cloudflare tunnel for webhooks, which accepts only `POST /hooks/...`.
- **Secrets never in git.** Everything holds references; values are resolved
  when they're needed.
- **Everything watched.** Each service has a health check, each scheduled job a
  heartbeat, and alerts go to a chat room an agent listens to.

## How long it takes

About two hours of an agent's time, most of it downloads and waiting for Argo
CD, plus perhaps half an hour of yours, mostly in guide 01 (accounts and
tokens). The steps that need you are marked **Person:**.

Not ready yet: an end-to-end test that builds all of this on a throwaway rented
host on every change. Until it runs, expect a step or two to need fixing on your
hardware. When you hit one, fix it in your copy and, if it's not specific to
you, send it upstream as an issue or pull request.

Next: [01. Before you start](01-before-you-start.md).
