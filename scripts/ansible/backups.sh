#!/usr/bin/env bash
set -euo pipefail

# shellcheck disable=SC1091
source "$(dirname "$0")/../shared/common.sh"

cd "$(dirname "$0")/../.."
check_project_root

log "$BLUE" "Deploying restic backups..."
run_ansible_playbook "backups" "Deploying restic backups" --secrets backups "$@"
show_success "Deploying restic backups"
