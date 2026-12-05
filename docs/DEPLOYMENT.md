# Deployment order

The step-by-step build is [guides/](guides/README.md); this is the order in
short, for someone who has done it before.

1. `config/site.yaml`, `config/network.yaml`, `scripts/rename-site.sh`, the four
   `terraform/*/backend.tf`; the Terraform state bucket in B2 (by hand).
2. `scripts/setup/onepassword-items.sh create`, then fill in what it lists.
3. `./terraform/run_terraform.sh tailscale apply`; the two `tag:infra` OAuth
   clients (by hand).
4. The PVE exporter's API token; `./scripts/ansible/host.sh`;
   `./scripts/ansible/zfs.sh`; `pve_device_id` and `tailscale apply` again.
5. `./terraform/run_terraform.sh proxmox apply`;
   `./scripts/ansible/k3s_host.sh`.
6. `./terraform/run_terraform.sh cloudflare apply`; `git push`;
   `./scripts/ansible/k3s_lxc.sh`; wait for Argo CD; DNS for `*.home_domain`.
7. The Matrix rooms (by hand); restart `alertmanager-matrix`.
8. `./terraform/run_terraform.sh backblaze apply`; the restic item;
   `./scripts/ansible/backups.sh`.
9. `./scripts/ansible/agents.sh`; sign in Claude Code per user (by hand).
10. The audit-check token; `scripts/setup/fleetlayer-node-enrol.sh` per node;
    `agents_vm_fleetlayer_enabled: true`; `./scripts/ansible/agents.sh`.
11. `./scripts/ansible/tailscale_exit_node.sh` and
    `./scripts/ansible/promtail.sh` for the guests' logs.

After the first run, `./scripts/full_setup.sh` reapplies the host, the guests
and the agents VM in order (not the other Terraform modules), and is safe to
repeat.

## Day to day

- Cluster changes: edit `k3s/`, then `./scripts/deploy_argocd.sh "message"`
  (formats, validates, commits, pushes, asks Argo CD to refresh).
- Host changes: edit the playbook, run its script under `scripts/ansible/`.
- New guest: follow [CONTAINER_SETUP_POLICY.md](CONTAINER_SETUP_POLICY.md).
- Before every commit: `./scripts/validate/all.sh`. The git hooks
  (`mise install && lefthook install`) format staged files for you.
