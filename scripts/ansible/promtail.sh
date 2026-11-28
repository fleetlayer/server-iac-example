#!/usr/bin/env bash
set -euo pipefail

# shellcheck disable=SC1091
source "$(dirname "$0")/../shared/common.sh"

cd "$(dirname "$0")/../.."
check_project_root

log "$BLUE" "Deploying Promtail..."
run_ansible_playbook "promtail" "Deploying Promtail" --secrets common "$@"
show_success "Deploying Promtail"
