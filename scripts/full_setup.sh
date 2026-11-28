#!/usr/bin/env bash
# Bring the whole lab up from nothing, in dependency order. Every phase is
# idempotent, so re-running it converges an existing setup.
set -euo pipefail

# shellcheck disable=SC1091
source "$(dirname "$0")/shared/common.sh"
cd "$(dirname "$0")/.."

phase() { log "$BLUE" "== $*"; }

phase "1/6 Proxmox host (packages, Tailscale, notifications, exporters)"
./scripts/ansible/host.sh

phase "2/6 ZFS datasets"
./scripts/ansible/zfs.sh

phase "3/6 Guests (Terraform)"
./scripts/terraform/proxmox.sh

phase "4/6 K3s and Argo CD"
./scripts/ansible/k3s_host.sh
./scripts/ansible/k3s_lxc.sh

phase "5/6 Guests' configuration"
./scripts/ansible/agents.sh
./scripts/ansible/tailscale_exit_node.sh

phase "6/6 Backups and log shipping"
./scripts/ansible/backups.sh
./scripts/ansible/promtail.sh

K3S_IP=$(yq '.networks.main.hosts.k3s' config/network.yaml)
log "$GREEN" "Done. Argo CD: http://$K3S_IP:30080 (it now syncs k3s/ from git)"
