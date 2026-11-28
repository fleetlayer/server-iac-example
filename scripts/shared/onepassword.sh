#!/usr/bin/env bash
# Shared 1Password CLI helpers.
#
# Auth, in order: OP_SERVICE_ACCOUNT_TOKEN (env, OP_SERVICE_ACCOUNT_TOKEN_FILE
# or ~/.config/op/service-account-token: no prompts, good for agents and CI),
# a 1Password Connect server (OP_CONNECT_HOST/OP_CONNECT_TOKEN), or the
# desktop app's sign-in for OP_ACCOUNT.

OP_DEFAULT_ACCOUNT="${OP_DEFAULT_ACCOUNT:-my.1password.com}"

set_default_op_account() {
    if [[ -z "${OP_SERVICE_ACCOUNT_TOKEN:-}" && -z "${OP_CONNECT_TOKEN:-}" && -z "${OP_ACCOUNT:-}" ]]; then
        export OP_ACCOUNT="$OP_DEFAULT_ACCOUNT"
    elif [[ -n "${OP_ACCOUNT:-}" ]]; then
        export OP_ACCOUNT
    fi
}

load_op_service_account_token() {
    if [[ -n "${OP_SERVICE_ACCOUNT_TOKEN:-}" ]]; then
        return 0
    fi

    local candidate
    for candidate in \
        "${OP_SERVICE_ACCOUNT_TOKEN_FILE:-}" \
        "$HOME/.config/op/service-account-token"
    do
        if [[ -n "$candidate" && -r "$candidate" ]]; then
            export OP_SERVICE_ACCOUNT_TOKEN
            OP_SERVICE_ACCOUNT_TOKEN="$(<"$candidate")"
            return 0
        fi
    done

    return 1
}

op_can_authenticate() {
    if [[ -n "${OP_SERVICE_ACCOUNT_TOKEN:-}" || -n "${OP_CONNECT_TOKEN:-}" || -n "${OP_CONNECT_HOST:-}" ]]; then
        op vault list >/dev/null 2>&1
        return $?
    fi

    set_default_op_account
    op vault list --account "$OP_ACCOUNT" >/dev/null 2>&1
}

ensure_op_auth() {
    if ! command -v op >/dev/null 2>&1; then
        echo "Error: 1Password CLI (op) is not installed." >&2
        return 1
    fi

    load_op_service_account_token || true
    set_default_op_account

    if op_can_authenticate; then
        return 0
    fi

    if [[ -n "${OP_ACCOUNT:-}" && -t 0 && -t 1 ]]; then
        op signin --account "$OP_ACCOUNT" >/dev/null 2>&1 || true
        if op_can_authenticate; then
            return 0
        fi
    fi

    echo "Error: Not authenticated to 1Password." >&2
    echo "Fixes:" >&2
    echo "  1. Unlock/sign in to 1Password for account ${OP_ACCOUNT:-$OP_DEFAULT_ACCOUNT}" >&2
    echo "  2. Or set OP_SERVICE_ACCOUNT_TOKEN (or OP_SERVICE_ACCOUNT_TOKEN_FILE)" >&2
    echo "  3. Or set OP_CONNECT_HOST and OP_CONNECT_TOKEN" >&2
    return 1
}

load_op_service_account_token || true
set_default_op_account
