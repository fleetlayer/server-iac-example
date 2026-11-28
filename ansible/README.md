# Ansible

Run playbooks through the wrappers in `scripts/ansible/` (they pick the right
secrets files), or directly:

```bash
cd ansible
./run_playbook.sh playbooks/host.yml --secrets common [ansible-playbook args...]
```

- `inventory.py`: dynamic inventory from `config/network.yaml`.
- `group_vars/all.yml`: exposes `config/site.yaml` as `site` and the network
  layout as `networks`/`devices`.
- `secrets/*.yml`: 1Password references only, resolved by `inject_secrets.sh` at
  run time into a private temp file.
- `ansible.cfg`: Mitogen strategy (`serverscom.mitogen`); install collections
  with `ansible-galaxy collection install -r requirements.yml`.

| Playbook                                           | Target           | What                                              |
| -------------------------------------------------- | ---------------- | ------------------------------------------------- |
| `host.yml`                                         | Proxmox host     | Packages, Tailscale, notifications, exporters     |
| `zfs.yml`                                          | Proxmox host     | Datasets the guests mount                         |
| `k3s_host.yml`                                     | Proxmox host     | LXC settings the K3s container needs              |
| `k3s_lxc.yml`                                      | K3s LXC          | K3s, Argo CD, bootstrap secrets, root Application |
| `agents.yml`                                       | Agents VM        | One Unix user per agent role                      |
| `tailscale_exit_node.yml`                          | Example LXC      | Tailscale exit node                               |
| `backups.yml`                                      | Proxmox host     | restic to B2                                      |
| `promtail.yml`                                     | All hosts        | Journal to Loki                                   |
| `security_updates.yml`                             | All but the host | Unattended security upgrades                      |
| `upgrade.yml`                                      | All              | Manual full upgrade                               |
| `prometheus_node_exporter.yml`, `pve_exporter.yml` | Proxmox host     | Metrics (imported by host.yml)                    |
