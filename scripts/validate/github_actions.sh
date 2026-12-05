#!/usr/bin/env bash
set -euo pipefail

# The GitHub Actions workflows: actionlint for mistakes (bad expressions, unknown keys, shellcheck on run: blocks)
# and zizmor for security (template injection, broad permissions, unpinned actions, persisted credentials).
# zizmor's accepted findings are in .github/zizmor.yml. With GH_TOKEN set, zizmor also runs its online audits
# (known-vulnerable actions, impostor commits); CI sets it.

# shellcheck disable=SC1091
source "$(dirname "$0")/../shared/common.sh"
cd "$(git rev-parse --show-toplevel)"
use_mise_tools
require_tool actionlint
require_tool zizmor

log "$BLUE" "🔧 Linting GitHub Actions workflows..."
actionlint
log "$GREEN" "✅ actionlint passed"

log "$BLUE" "🔒 Auditing GitHub Actions workflows with zizmor..."
if [[ -z "${GH_TOKEN:-}" ]]; then
    log "$YELLOW" "   No GH_TOKEN: the online audits are skipped (CI runs them)"
    zizmor --quiet --offline .
else
    zizmor --quiet .
fi
log "$GREEN" "✅ zizmor passed"
