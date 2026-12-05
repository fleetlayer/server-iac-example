#!/usr/bin/env bash
set -euo pipefail

# Source shared utilities
# shellcheck disable=SC1091
source "$(dirname "$0")/../shared/common.sh"

if ! detect_node_package_manager; then
    log "$RED" "❌ No supported Node.js package manager is installed"
    exit 1
fi

# Check if prettier is available
if ! node_exec prettier --version >/dev/null 2>&1; then
    log "$RED" "❌ Prettier not found. Installing with $NODE_PACKAGE_MANAGER_NAME..."
    node_install_dependencies
fi

# Formats every file: Terraform with terraform fmt, the rest with Prettier. The git hook (lefthook.yml) already
# formats what you commit; run this after a bulk change. No check fails on formatting, so there's no --check mode.

log "$BLUE" "✨ Formatting Terraform files..."
terraform fmt -recursive terraform/
log "$GREEN" "✅ Terraform files have been formatted"

log "$BLUE" "✨ Formatting files with Prettier..."
node_exec prettier --write "**/*.{md,yml,yaml,json,js,ts,html,css,scss}" --ignore-unknown
log "$GREEN" "✅ All files have been formatted"
