# Agent instructions

This repository describes a whole self-hosted server as code: one Proxmox host,
its guests (created by Terraform, configured by Ansible), a K3s cluster whose
apps Argo CD reconciles from `k3s/`, and an agents VM where AI agents run, one
Unix user per role, each with its own Fleetlayer node.

You're probably here for one of two reasons:

- **Building a new server from this example.** Follow
  [docs/guides/](docs/guides/README.md) in order. Each guide says what it
  builds, what only the person can do (**Person:**), the commands, and a
  **Check** to pass before the next one. Don't skip a check: a mistake found
  where it was made takes minutes; found three guides later, hours.
- **Changing a server built from it.** Read the rules below and
  [docs/OVERVIEW.md](docs/OVERVIEW.md), then the `AGENTS.md` in the folder you
  change (`k3s/AGENTS.md`).

## Rules

- **No ad-hoc changes.** Never fix a server by hand (ssh, `kubectl exec`,
  `kubectl apply`, clicking in a UI). Change the playbook, manifest or Terraform
  file and apply it from there. Provisioning inside the cluster is a Job or an
  init container, not a manual command. Looking around by hand is fine; the fix
  goes in the code. (Enrolling a Fleetlayer node and minting a token are state,
  not configuration: the scripts under `scripts/setup/` do those.)
- **Secrets by reference only.** Files hold `op://vault/item/field` references
  or `ExternalSecret`s. Never commit a value, and never print one.
- **New secret: make the item, then ask.** Add it to
  `config/onepassword-items.yaml`, run
  `scripts/setup/onepassword-items.sh create` (it makes the item, with random
  values where it can and `REPLACE_ME` where the person must paste), and tell
  the person the item and field. Never ask them to paste a secret into chat.
- **Fail fast.** Scripts use `set -euo pipefail` and stop on the first error;
  never collect errors and carry on, never fall back to a default that hides a
  missing setting.
- **Validate everything before committing.** Run `./scripts/validate/all.sh` and
  gate on its exit code. If it shows problems anywhere, they're yours to fix.
- **Install the git hooks once:** `mise install && lefthook install`. The
  pre-commit hook formats staged files (terraform fmt, Prettier), fixes typos
  and scans for secrets; the pre-push hook runs the quick checks. Formatting
  never fails CI, so never add a format check: the hook fixes it.
- **Every exception has a reason.** Accepted findings live in one file per tool,
  each entry with why: `.betterleaks.toml` and `.betterleaksignore` (secrets),
  `_typos.toml` (spelling), `.trivyignore.yaml` (Trivy, with a date to look
  again), `.github/zizmor.yml` if it exists (workflows). Fix a finding before
  you allow-list it.
- **Plan before apply.** Always `terraform plan` before `terraform apply`, and
  read it: a guest marked for replacement loses its disk.
- **Site values live in `config/`.** Addresses in `config/network.yaml`, the
  rest in `config/site.yaml`; [VARIABLES.md](VARIABLES.md) says where each one
  is used. Generate data from these files rather than hardcoding it.
- **Everything in the background is watched.** A new timer, CronJob or daemon
  gets a Gatus heartbeat or a health check in the same change, and the check
  must catch the way it really fails (its last successful run, not just that the
  process is up). Alerts go to the Matrix room an agent listens to.
- **Trust follows Unix users.** Every process of a Unix user can read what any
  of that user's agents can, and act as any of its sessions. An agent that reads
  strangers' text (email, issues, web pages) gets its own user; anything trusted
  more than the agents beside it gets another. Grants attach to the role (the
  user and its node), never to one session.
- **Ask the person only for what needs them**: creating accounts, approving a
  device, pasting a token, anything that costs money. Batch these into one list.

## Where things go

| Task                      | Location                                                                                                                                                                                                                  |
| ------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| New guest (VM or LXC)     | `terraform/proxmox/<name>.tf` + `config/network.yaml` + `ansible/inventory.py`                                                                                                                                            |
| Host or guest setup       | `ansible/playbooks/*.yml`, `ansible/roles/*`                                                                                                                                                                              |
| New agent role            | `ansible/roles/agents_vm/defaults/main.yml` (`agents_vm_agents`) + `terraform/tailscale/acl.json` + `k3s/resources/fleetlayer-config/acl-configmap.yaml` + a Gatus endpoint ([guide 11](docs/guides/11-adding-things.md)) |
| Helm app in K3s           | `k3s/apps/<name>/{application,values}.yaml` (only those two files)                                                                                                                                                        |
| Raw manifests             | `k3s/resources/<name>-config/`                                                                                                                                                                                            |
| Secrets                   | `config/onepassword-items.yaml` + the 1Password item + an `ExternalSecret` or an `op://` reference                                                                                                                        |
| Alert rules               | `k3s/resources/monitoring/`                                                                                                                                                                                               |
| Health checks, heartbeats | `k3s/apps/gatus/values.yaml`                                                                                                                                                                                              |
