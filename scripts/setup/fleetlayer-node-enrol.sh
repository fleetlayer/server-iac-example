#!/usr/bin/env bash
# Enrols a Fleetlayer node with the control plane in K3s and keeps its token in
# 1Password (item fleetlayer-node-<name>, field password), never on screen.
# ansible/roles/agents_vm reads it from there when it sets the node up.
#
#   scripts/setup/fleetlayer-node-enrol.sh <name> [--owner <person>]
#
# Node names on the agents VM: `agents` for the login user, `agents-<user>` for
# each agent user (they're what k3s/resources/fleetlayer-config/acl-configmap.yaml
# matches). Enrolling a name again replaces its token: rerun the agents
# playbook afterwards so the node gets the new one.
set -euo pipefail

cd "$(dirname "$0")/../.."
# shellcheck disable=SC1091
source scripts/shared/onepassword.sh

name="${1:?usage: $0 <name> [--owner <person>]}"
shift
owner_args=("$@")
[[ "$name" =~ ^[a-z0-9][a-z0-9-]*$ ]] || {
    echo "❌ a node name is lower-case letters, digits and hyphens: $name" >&2
    exit 2
}

set_default_op_account
load_op_service_account_token || true

vault="$(yq -r '.onepassword.vault' config/site.yaml)"
k3s="$(yq -r '.networks.main.hosts.k3s' config/network.yaml)"
item="fleetlayer-node-$name"

# The control binary inside the pod (k3s/apps/fleetlayer/values.yaml), on its
# own database. distroless has no shell, so the binary runs directly.
token="$(ssh "root@$k3s" kubectl -n fleetlayer exec deploy/fleetlayer -c main -- \
    /opt/fleetlayer/fleetlayer-control --db /data/control.db node add "$name" "${owner_args[@]}" |
    tail -n 1 | tr -d '[:space:]')"
[[ -n "$token" ]] || {
    echo "❌ the control plane printed no token for $name" >&2
    exit 1
}

if op item get "$item" --vault "$vault" >/dev/null 2>&1; then
    op item edit "$item" --vault "$vault" "password=$token" >/dev/null
    echo "✅ $name enrolled again; its new token replaced the one in $vault/$item"
else
    op item create --vault "$vault" --category "Secure Note" --title "$item" "password[password]=$token" >/dev/null
    echo "✅ $name enrolled; its token is in $vault/$item"
fi
echo "   Next: ./scripts/ansible/agents.sh (installs it on the node)"
