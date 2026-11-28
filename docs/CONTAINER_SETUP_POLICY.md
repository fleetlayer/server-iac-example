# LXC Container Setup Policy

## Overview

All LXC containers MUST be created via Terraform and configured via Ansible. No
manual/ad-hoc installation.

## Terraform Requirements

1. **Container Definition** (`terraform/proxmox/<name>.tf`):
   - Use `proxmox_virtual_environment_container` resource
   - Set proper tags including "iac"
   - Configure network from `module.network.main.hosts.<name>`
   - Include SSH key via `user_account.keys`

2. **Network** (`config/network.yaml`):
   - Add host IP to `networks.main.hosts.<name>`

3. **Variables** (`terraform/proxmox/variables.tf`):
   - Add container_id variable with default

4. **Inventory** (`ansible/inventory.py`):
   - Add host to `_meta.hostvars`
   - Add to relevant groups if needed

## Ansible Requirements

1. **Common Role** - Every container playbook MUST include:

   ```yaml
   roles:
     - role: common # Ensures SSH is running
     - role: <specific_role>
   ```

2. **SSH Service** - The `common` role ensures:
   - openssh-server is installed
   - SSH service is enabled and started
   - Timezone is set

3. **SSH Keys** - Terraform sets your key (`user_ssh_public_key`) at creation;
   add more from Ansible if you need them.

## Known Issues

- SSH service doesn't auto-start in new LXC containers
- Must run Ansible common role after Terraform to fully provision

## Checklist for New Container

- [ ] Copy `terraform/proxmox/tailscale-exit-node.tf` as a starting point
- [ ] Add IP to config/network.yaml
- [ ] Add variable for container_id
- [ ] Add host to ansible/inventory.py
- [ ] Create Ansible role for app-specific config
- [ ] Create playbook including common role
- [ ] Apply Terraform
- [ ] Run Ansible playbook
- [ ] Verify SSH access
