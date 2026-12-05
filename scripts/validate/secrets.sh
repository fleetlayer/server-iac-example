#!/usr/bin/env bash
set -euo pipefail

# Scan the whole git history for secrets with Betterleaks: a secret removed in a later commit is still public.
# Patterns that only look like secrets are allow-listed in .betterleaks.toml; single false positives, with their
# reasons, in .betterleaksignore.

# shellcheck disable=SC1091
source "$(dirname "$0")/../shared/common.sh"
cd "$(git rev-parse --show-toplevel)"
use_mise_tools
require_tool betterleaks

log "$BLUE" "🔐 Scanning the history for secrets..."
betterleaks git --no-banner --redact --config .betterleaks.toml .
log "$GREEN" "✅ No secrets found"
