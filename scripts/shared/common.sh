#!/usr/bin/env bash
# Common shared utilities - sources both logging and utils

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Source shared utilities
# shellcheck disable=SC1091
source "$SCRIPT_DIR/logging.sh"

# shellcheck disable=SC1091
source "$SCRIPT_DIR/onepassword.sh"

# shellcheck disable=SC1091
source "$SCRIPT_DIR/node-package-manager.sh"

# shellcheck disable=SC1091
source "$SCRIPT_DIR/utils.sh" 

# shellcheck disable=SC1091
source "$SCRIPT_DIR/venv.sh" 

# Helm for Linux, pinned (scripts/setup/packages.sh installs it, verify.sh checks it). Helm 4.3.3 refuses the bjw-s
# app-template chart's schema ("external schema $ref resolution is not supported"), which failed the daily
# validation on 18 Dec 2026 when GitHub's runner image brought it. Move past 4.3.2 once a release lints app-template.
# shellcheck disable=SC2034
HELM_VERSION="4.3.2"
# shellcheck disable=SC2034
HELM_SHA256="d1c0278d46beab79582d7e50f5b3dc206944ba8e577cde618513fd07daa53983"
