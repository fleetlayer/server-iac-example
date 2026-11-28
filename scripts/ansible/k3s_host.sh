#!/usr/bin/env bash
set -euo pipefail

# shellcheck disable=SC1091
source "$(dirname "$0")/../shared/common.sh"

cd "$(dirname "$0")/../.."
check_project_root

log "$BLUE" "Configuring the K3s LXC on the Proxmox host..."
run_ansible_playbook "k3s_host" "Configuring the K3s LXC on the Proxmox host" --secrets common "$@"
show_success "Configuring the K3s LXC on the Proxmox host"
