#!/usr/bin/env bash
set -euo pipefail

# Source shared utilities
# shellcheck disable=SC1091
source "$(dirname "$0")/../shared/common.sh"

# Set environment variables for non-interactive operation
export DEBIAN_FRONTEND=noninteractive
export TZ=UTC
export TERM=xterm

echo "📦 Installing Node.js dependencies..."

if ! detect_node_package_manager; then
    log "$RED" "❌ No supported Node.js package manager is installed"
    exit 1
fi

node_install_dependencies

echo "✅ Node.js dependencies installation complete!"
