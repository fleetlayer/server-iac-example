#!/usr/bin/env bash
set -euo pipefail

# Trivy's misconfiguration checks over the Terraform, Kubernetes manifests and Helm values: privileged pods, open
# security groups, missing security contexts. HIGH and CRITICAL findings fail; accepted ones are in
# .trivyignore.yaml, each with its reason and a date to look again.

# shellcheck disable=SC1091
source "$(dirname "$0")/../shared/common.sh"
cd "$(git rev-parse --show-toplevel)"
use_mise_tools
require_tool trivy

log "$BLUE" "🛡️  Checking infrastructure config with Trivy..."
trivy config --quiet --severity HIGH,CRITICAL --ignorefile .trivyignore.yaml --exit-code 1 .
log "$GREEN" "✅ No HIGH or CRITICAL misconfigurations"
