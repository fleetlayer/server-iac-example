#!/usr/bin/env bash
set -euo pipefail

# shellcheck disable=SC1091
source "$(dirname "$0")/../shared/common.sh"

cd "$(dirname "$0")/../.."
check_project_root

log "$BLUE" "Installing K3s and Argo CD..."
run_ansible_playbook "k3s_lxc" "Installing K3s and Argo CD" --secrets common,k3s "$@"
show_success "Installing K3s and Argo CD" k3s
