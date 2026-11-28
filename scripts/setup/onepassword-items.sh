#!/usr/bin/env bash
# Creates the 1Password items listed in config/onepassword-items.yaml, and
# reports which still need the person.
#
#   scripts/setup/onepassword-items.sh create   make every missing item: random
#                                               values for `generate` fields,
#                                               REPLACE_ME for the person's
#   scripts/setup/onepassword-items.sh check    list what's missing or still
#                                               REPLACE_ME; exits 1 if anything is
#
# Never prints a secret value. Items marked `terraform` are made by their
# Terraform module and only checked once that module has been applied
# (check --after-terraform).
set -euo pipefail

cd "$(dirname "$0")/../.."
# shellcheck disable=SC1091
source scripts/shared/onepassword.sh

mode="${1:-}"
after_terraform=false
[[ "${2:-}" == "--after-terraform" ]] && after_terraform=true
case "$mode" in
    create | check) ;;
    *)
        echo "usage: $0 create|check [--after-terraform]" >&2
        exit 2
        ;;
esac

for tool in op yq jq openssl; do
    command -v "$tool" >/dev/null || {
        echo "❌ $tool is not installed (scripts/setup/dev.sh installs it)" >&2
        exit 1
    }
done

set_default_op_account
load_op_service_account_token || true

vault="$(yq -r '.onepassword.vault' config/site.yaml)"
[[ -n "$vault" && "$vault" != "null" ]] || {
    echo "❌ onepassword.vault is not set in config/site.yaml" >&2
    exit 1
}
op vault get "$vault" >/dev/null || {
    echo "❌ can't open the 1Password vault '$vault': create it, or sign in to op" >&2
    exit 1
}

items_json="$(yq -o=json '.items' config/onepassword-items.yaml)"
existing="$(op item list --vault "$vault" --format json | jq -r '.[].title')"

random_value() { openssl rand -base64 48 | tr -d '/+=\n' | head -c 40; }

missing=0
for item in $(jq -r 'keys[]' <<<"$items_json"); do
    spec="$(jq -c --arg i "$item" '.[$i]' <<<"$items_json")"

    if [[ "$spec" == '"terraform"' ]]; then
        if $after_terraform && ! grep -qxF "$item" <<<"$existing"; then
            echo "⏳ $item: not there yet (its Terraform module writes it)"
            missing=$((missing + 1))
        fi
        continue
    fi

    if ! grep -qxF "$item" <<<"$existing"; then
        if [[ "$mode" == check ]]; then
            echo "❌ $item: missing (run: $0 create)"
            missing=$((missing + 1))
            continue
        fi
        args=()
        while IFS=$'\t' read -r field kind; do
            case "$kind" in
                generate) args+=("${field}[password]=$(random_value)") ;;
                value:*) args+=("${field}[text]=${kind#value: }") ;;
                person:*) args+=("${field}[password]=REPLACE_ME") ;;
                *)
                    echo "❌ $item.$field: unknown kind '$kind'" >&2
                    exit 1
                    ;;
            esac
        done < <(jq -r 'to_entries[] | [.key, .value] | @tsv' <<<"$spec")
        op item create --vault "$vault" --category "Secure Note" --title "$item" "${args[@]}" >/dev/null
        echo "✅ $item: created"
    fi

    # Fields the person has to fill
    while IFS=$'\t' read -r field hint; do
        value="$(op read "op://$vault/$item/$field" 2>/dev/null || true)"
        if [[ -z "$value" || "$value" == "REPLACE_ME" ]]; then
            echo "✋ $item / $field: ${hint#person: }"
            missing=$((missing + 1))
        fi
    done < <(jq -r 'to_entries[] | select(.value | startswith("person:")) | [.key, .value] | @tsv' <<<"$spec")
done

if ((missing > 0)); then
    echo
    echo "$missing value(s) still to fill in, in the '$vault' vault."
    [[ "$mode" == check ]] && exit 1
fi
[[ "$mode" == check ]] && echo "✅ Every 1Password item is filled in."
exit 0
