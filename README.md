# server-iac-example

A whole self-hosted server as code, written for an AI agent to build for you.

Point a Claude Code or Codex session at this repository, give it SSH to a fresh
[Proxmox](https://www.proxmox.com/en/proxmox-virtual-environment/overview) host,
and it sets up the rest in a couple of hours, asking you only for what needs a
person (creating accounts, approving a device, pasting a token):

```text
Read https://github.com/fleetlayer/server-iac-example (start with llms.txt and
AGENTS.md) and set up my Proxmox host at root@<address> the way its guides
describe. Ask me for anything only I can do, all at once.
```

It's a sanitised cut of a real home server that has run a fleet of AI agents
every day for months, reduced to the parts worth copying. Every site-specific
value is a placeholder (`example.com`, `10.0.0.0/24`): see
[VARIABLES.md](VARIABLES.md). Part of [Fleetlayer](https://fleetlayer.ai), and
useful without it.

## What you get

| Layer           | Tool                        | What it manages                                                                                                                                                                                                                          |
| --------------- | --------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Guests          | Terraform (`bpg/proxmox`)   | A K3s container, an agents VM, an example container (a Tailscale exit node)                                                                                                                                                              |
| Tailnet         | Terraform (`tailscale`)     | Access policy, tags, split DNS, OAuth clients written to 1Password                                                                                                                                                                       |
| DNS and tunnel  | Terraform (`cloudflare`)    | Your zone's records, and one Cloudflare Tunnel for webhooks                                                                                                                                                                              |
| Offsite storage | Terraform (`b2`)            | The backup bucket and its restic key; Terraform's own state lives in B2 too                                                                                                                                                              |
| Host and guests | Ansible                     | The Proxmox host, K3s and the Argo CD bootstrap, the agents VM, restic, Promtail, unattended upgrades                                                                                                                                    |
| Cluster apps    | Argo CD ApplicationSets     | Traefik, MetalLB, cert-manager, External Secrets + 1Password Connect, Prometheus/Grafana/Alertmanager, Loki, Gatus, PostgreSQL, Matrix Synapse (the alert room), Fleetlayer's control plane, the Tailscale operator, Reflector, Reloader |
| Agents          | Ansible (`roles/agents_vm`) | One Unix user per agent role, each with herdr, Claude Code and a Fleetlayer node, under an access policy in git                                                                                                                          |

Alerts flow Prometheus → Alertmanager → a Matrix bot → `#infrastructure-alerts`.
Scheduled jobs push heartbeats to Gatus, and a missed heartbeat alerts the same
way. Secrets live in 1Password and reach every layer by reference, never by
value.

## Start here

- **People:** [docs/guides/00-overview.md](docs/guides/00-overview.md) explains
  what goes where and why, and what you'll be asked to do.
- **Agents:** [AGENTS.md](AGENTS.md), then [docs/guides/](docs/guides/README.md)
  in order. Each guide ends with a check to pass before the next.

## Layout

```
config/          site.yaml (your values), network.yaml (addresses), onepassword-items.yaml (every secret)
terraform/       proxmox, tailscale, cloudflare, backblaze, modules/network, run_terraform.sh
ansible/         inventory.py, playbooks/, roles/, secrets/ (1Password references only)
k3s/             ApplicationSets; apps/<name>/{application,values}.yaml; resources/<name>-config/
scripts/         setup/, validate/, ansible/ and terraform/ wrappers, deploy_argocd.sh, full_setup.sh
docs/            guides/ (the build, in order), overview, services/, skills/
skills/          an agent skill for working on a server built from this
```

## Principles

- **Everything in code.** No hand-run commands on servers: a fix goes into a
  playbook, a manifest or a Terraform file, and is applied from there.
- **Secrets by reference.** Files hold `op://vault/item/field` references;
  values are resolved at run time (`op inject`, External Secrets).
- **A Unix user per agent role.** It's the boundary the machine enforces, so
  secrets, network rules and access rules attach to it, never to a session.
- **Fail loudly, watch everything.** Scripts stop on the first error; every
  background job has a heartbeat or a health check that alerts.

## Status

Every piece comes from a setup that runs daily, but this cut as a whole hasn't
yet been built from scratch on fresh hardware by an automated test: that test,
on a throwaway rented host, is coming. Until then expect a step or two that
needs fixing on your hardware, and please send what you find as an issue or a
pull request.

## License

Apache License 2.0. See [LICENSE](LICENSE) and [NOTICE](NOTICE).
