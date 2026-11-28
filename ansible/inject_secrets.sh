#!/usr/bin/env bash
# Script to inject secrets from 1Password and output processed YAML
# Usage: ./inject_secrets.sh [secret_files...]
# Secret files live in secrets/ and hold op:// references only, never values.

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck disable=SC1091
source "$SCRIPT_DIR/../scripts/shared/onepassword.sh"

# Handle --check flag: only verify authentication, don't process secrets
if [[ "${1:-}" == "--check" ]]; then
    if ensure_op_auth >/dev/null 2>&1; then
        exit 0
    else
        exit 1
    fi
fi

# Check if 1Password CLI is installed
if ! command -v op &> /dev/null; then
    echo "Error: 1Password CLI (op) is not installed." >&2
    echo "Install it with: brew install 1password-cli" >&2
    exit 1
fi

if ! ensure_op_auth; then
    exit 1
fi

# Get the directory where this script is located and cd into it
cd "$SCRIPT_DIR"

if [[ $# -eq 0 ]]; then
    echo "Error: name at least one secrets file (e.g. common, k3s)" >&2
    exit 1
fi

# Combine specified secret files and inject
{
    echo "---"
    for file in "$@"; do
        if [[ -f "$file" ]]; then
            # Skip the --- header from each file, output content
            tail -n +2 "$file"
            echo ""
        elif [[ -f "secrets/$file" ]]; then
            tail -n +2 "secrets/$file"
            echo ""
        elif [[ -f "secrets/$file.yml" ]]; then
            tail -n +2 "secrets/$file.yml"
            echo ""
        else
            echo "Error: Secret file not found: $file" >&2
            exit 1
        fi
    done
} | op inject | awk -f indent_yaml.awk
