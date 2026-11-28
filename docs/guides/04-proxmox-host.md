# 04. The Proxmox host

Builds: the host's packages and settings, Tailscale on the host (as a subnet
router for your LAN, so the tailnet reaches every guest), the ZFS datasets the
guests mount, Proxmox's notifications to the alert room, and the node and PVE
exporters Prometheus scrapes.

## 1. Install Proxmox

**Person:** install Proxmox VE from its ISO on the machine.

- Disks: ZFS. A mirror (RAID1) on two SSDs if you have them, so one dead disk
  isn't a lost server. The installer names this pool `rpool`.
- A second pool named `tank` for bulk data and backup staging, if you have more
  disks. With only one pool, rename `tank` to `rpool` in
  `ansible/playbooks/zfs.yml`, `ansible/playbooks/backups.yml` and
  `terraform/proxmox/k3s-cluster.tf`.
- A static address: the `hosts.proxmox` address from `config/network.yaml`.
- A strong root password, which goes into the `proxmox-root` item.

Then put your SSH public key on it (`ssh-copy-id root@<address>`), and check the
agent can log in without a password: `ssh root@<address> pveversion`.

The repository assumes the node is named `pve` (`proxmox.node_name`). If you
named it something else, change `config/site.yaml` and the inventory host in
`ansible/inventory.py`.

## 2. The read-only API token for the PVE exporter

On the host (an agent can run these over SSH):

```bash
pveum user add prometheus@pve
pveum aclmod / -user prometheus@pve -role PVEAuditor
pveum user token add prometheus@pve pve-exporter --privsep 0
```

Put the token value it prints into `pve-exporter-token` / `credential`
(`op item edit pve-exporter-token --vault infrastructure "credential=<value>"`),
without echoing it anywhere else.

## 3. Configure the host

```bash
./scripts/ansible/host.sh
./scripts/ansible/zfs.sh
```

`host.sh` joins the host to the tailnet with `tag:infra`, advertising the LAN as
a subnet route (approved automatically by the policy's `autoApprovers`). The
Proxmox notification webhook it configures points at the alert room, which
doesn't exist until guide 07: Proxmox keeps retrying, which is fine.

Now set `pve_device_id` (guide 03, step 2) and apply `tailscale` again.

## Check

```bash
ssh root@<address> 'tailscale status | head -3; zfs list -o name | grep -E "k3s|backups"; systemctl is-active node_exporter pve_exporter'
curl -s http://<address>:9221/pve?target=localhost | grep -c '^pve_'   # a number above 0
```

From the laptop, over the tailnet: `ping <hosts.proxmox address>` answers with
the laptop off the LAN (or with Wi-Fi off and a phone hotspot on).

Next: [05. Guests](05-guests.md).
