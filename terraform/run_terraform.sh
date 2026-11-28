#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# 1Password: the service account token when there is one, else
# the app's sign-in
# shellcheck disable=SC1091
source "$SCRIPT_DIR/../scripts/shared/onepassword.sh"

# Default to proxmox if no module specified
MODULE="${1:-proxmox}"

# Validate module exists
if [[ ! -d "$(dirname "$0")/$MODULE" ]]; then
    echo "Error: Module '$MODULE' not found"
    echo "Available modules:"
    for dir in "$(dirname "$0")"/*; do
        if [[ -d "$dir" && "$(basename "$dir")" != "run_terraform.sh" ]]; then
            basename "$dir"
        fi
    done
    exit 1
fi

# Shift arguments to remove module name
if [[ $# -gt 0 ]]; then
    shift
fi

# Change to the specified module directory
cd "$(dirname "$0")/$MODULE"

# Set Ansible environment variables for Terraform
SCRIPT_DIR="$(dirname "$0")"
ANSIBLE_CONFIG="$SCRIPT_DIR/../ansible/ansible.cfg"
PATH="$SCRIPT_DIR/../venv/bin:$PATH"
export ANSIBLE_CONFIG
export PATH

# Auto-init if .terraform doesn't exist
if [[ ! -d ".terraform" ]]; then
    echo "Initializing Terraform..."
    direnv exec . terraform init
fi

# Use direnv to load environment variables and run terraform
direnv exec . terraform "$@"
