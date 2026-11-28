# Guides: building the server, in order

Follow these in order on a fresh Proxmox host. Each one says what it builds,
what only the person can do (**Person:**), the commands, and a **Check** to pass
before the next guide. The whole run takes an agent a couple of hours, most of
it waiting for downloads and Argo CD.

| #   | Guide                                      | Builds                                                          |
| --- | ------------------------------------------ | --------------------------------------------------------------- |
| 00  | [Overview](00-overview.md)                 | Nothing: what goes where, and why                               |
| 01  | [Before you start](01-before-you-start.md) | Your private copy, the accounts, `config/site.yaml`             |
| 02  | [Secrets](02-secrets.md)                   | Every 1Password item the rest reads                             |
| 03  | [Tailscale](03-tailscale.md)               | The tailnet's policy, tags and OAuth clients                    |
| 04  | [The Proxmox host](04-proxmox-host.md)     | Host packages, ZFS datasets, Tailscale, exporters               |
| 05  | [Guests](05-guests.md)                     | The K3s container, the agents VM, the example container         |
| 06  | [K3s and Argo CD](06-k3s-and-argocd.md)    | The cluster, Argo CD, and everything it deploys                 |
| 07  | [Monitoring and alerts](07-monitoring.md)  | Metrics, logs, health checks, heartbeats, alerts to a chat room |
| 08  | [Backups](08-backups.md)                   | restic to B2, with a heartbeat per job                          |
| 09  | [The agents VM](09-agents-vm.md)           | One Unix user per role, herdr, Claude Code                      |
| 10  | [Fleetlayer](10-fleetlayer.md)             | The control plane, a node per role, the access policy           |
| 11  | [Adding things](11-adding-things.md)       | A new role, service or guest, after it's built                  |

Reference while you go: [VARIABLES.md](../../VARIABLES.md) (every setting),
[OVERVIEW.md](../OVERVIEW.md) (the architecture), and the notes under
[skills/](../skills/) and [services/](../services/).
