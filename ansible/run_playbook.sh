#!/usr/bin/env bash
# Script to run Ansible playbooks with 1Password secret injection
# Usage: ./run_playbook.sh <playbook> [--secrets file1,file2,...] [ansible args...]

set -e

# Get the directory where this script is located and cd into it
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# 1Password for inject_secrets.sh and the playbooks' onepassword lookups: the
# service account token when there is one, else the app's sign-in
# shellcheck disable=SC1091
source "$SCRIPT_DIR/../scripts/shared/onepassword.sh"

# Activate root venv if present (go up one directory to find it)
if [ -d "../venv" ]; then
    # shellcheck disable=SC1091
    source ../venv/bin/activate
fi

# Parse arguments
PLAYBOOK="$1"
shift

SECRETS_FILES=()
ANSIBLE_ARGS=()

while [[ $# -gt 0 ]]; do
    case "$1" in
        --secrets)
            IFS=',' read -ra SECRETS_FILES <<< "$2"
            shift 2
            ;;
        *)
            ANSIBLE_ARGS+=("$1")
            shift
            ;;
    esac
done

# Inject secrets and run the playbook
echo "Injecting secrets from 1Password and running playbook..."

# First verify 1Password authentication before trying to inject secrets
# This provides clearer error messages than a pipe failure
if ! ./inject_secrets.sh --check "${SECRETS_FILES[@]}" 2>/dev/null; then
    echo "Error: Failed to authenticate with 1Password" >&2
    ./inject_secrets.sh --check "${SECRETS_FILES[@]}" 2>&1 || true
    exit 1
fi

# Materialize injected secrets into a private temp file rather than piping via
# @/dev/stdin. ansible-core >= 2.17 resolves /dev/stdin to a pipe:[inode] path
# it cannot stat, breaking the pipe approach; a real 0600 temp file (removed on
# exit) is version-independent and avoids leaking secrets via argv/env.
SECRETS_VARS_FILE="$(mktemp "${TMPDIR:-/tmp}/ansible-secrets.XXXXXX.yml")"
chmod 600 "$SECRETS_VARS_FILE"
cleanup_secrets() { rm -f "$SECRETS_VARS_FILE"; }
trap cleanup_secrets EXIT INT TERM

if [[ ${#SECRETS_FILES[@]} -gt 0 ]]; then
    echo "Using secrets: ${SECRETS_FILES[*]}"
    ./inject_secrets.sh "${SECRETS_FILES[@]}" > "$SECRETS_VARS_FILE"
else
    echo "---" > "$SECRETS_VARS_FILE"
fi
ansible-playbook "$PLAYBOOK" "${ANSIBLE_ARGS[@]}" --extra-vars "@${SECRETS_VARS_FILE}"
