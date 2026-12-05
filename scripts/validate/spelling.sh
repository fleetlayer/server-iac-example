#!/usr/bin/env bash
set -euo pipefail

# Spelling in code, docs and config, with typos (_typos.toml). The git hook fixes what it can in staged files.

# shellcheck disable=SC1091
source "$(dirname "$0")/../shared/common.sh"
cd "$(git rev-parse --show-toplevel)"
use_mise_tools
require_tool typos

log "$BLUE" "🔤 Checking spelling..."
typos
log "$GREEN" "✅ No spelling mistakes"
