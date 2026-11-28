#!/usr/bin/env bash
set -euo pipefail

# shellcheck disable=SC1091
source "$(dirname "$0")/../shared/common.sh"

cd "$(dirname "$0")/../.."
check_project_root

log "$BLUE" "Configuring the Tailscale exit node..."
run_ansible_playbook "tailscale_exit_node" "Configuring the Tailscale exit node" --secrets common "$@"
show_success "Configuring the Tailscale exit node" tailscale_exit_node
