#!/usr/bin/env bash
set -euo pipefail

# shellcheck disable=SC1091
source "$(dirname "$0")/../shared/common.sh"

cd "$(dirname "$0")/../.."
check_project_root

log "$BLUE" "Configuring the agents VM..."
run_ansible_playbook "agents" "Configuring the agents VM" --secrets agents "$@"
show_success "Configuring the agents VM" agents
