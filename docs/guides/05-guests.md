# 05. Guests: the containers and the VM

Builds, with Terraform (`terraform/proxmox`):

| Guest                          | Kind                                   | Default size                                                       | Address                     |
| ------------------------------ | -------------------------------------- | ------------------------------------------------------------------ | --------------------------- |
| `k3s-cluster` (ID 200)         | privileged LXC (Ubuntu 22.04)          | 8 cores, 16 GB, 128 GB root; K3s state and images on host datasets | `hosts.k3s`                 |
| `agents` (ID 120)              | VM (Debian 13 cloud image, cloud-init) | 4 cores, 16 GB, 80 GB                                              | `hosts.agents`              |
| `tailscale-exit-node` (ID 114) | unprivileged LXC (Debian 13)           | 1 core, 512 MB, 4 GB                                               | `hosts.tailscale_exit_node` |

Sizes and IDs are in `terraform/proxmox/variables.tf`; change them before the
first apply if your host is smaller, or the IDs are taken. Guidance: K3s with
this stack settles around 6 to 8 GB; each long-running agent session uses 0.5 to
1 GB; leave the host a few GB.

K3s runs in a privileged container rather than a VM: less memory overhead, and
its storage is ZFS datasets on the host (OpenEBS ZFS), which snapshot and back
up like everything else. `ansible/playbooks/k3s_host.yml` gives the container
the kernel settings K3s needs.

## 1. Apply

```bash
./terraform/run_terraform.sh proxmox init
./terraform/run_terraform.sh proxmox plan       # read it: three guests, two image downloads
./terraform/run_terraform.sh proxmox apply
./scripts/ansible/k3s_host.sh                   # the K3s container's LXC settings, on the host
```

## Check

```bash
ssh root@<hosts.proxmox> 'pct list; qm list'                     # 200 and 114 running, 120 running
ssh root@<hosts.k3s> 'uname -a'                                  # logs in with your key
ssh root@<hosts.proxmox> "qm guest cmd 120 network-get-interfaces" | grep -c '<hosts.agents>'  # the agent reports its address
./terraform/run_terraform.sh proxmox plan                        # "No changes."
```

The agents VM's admin login is `debian` (cloud-init, your key, passwordless
sudo): Ansible uses it, and it's the way in for an admin. Check it with
`ssh debian@<hosts.agents> true`. Guide 09 adds the login users for you and the
agents, without sudo.

Next: [06. K3s and Argo CD](06-k3s-and-argocd.md).
