#!/usr/bin/env bash
# Shared Node.js package manager helpers

NODE_PACKAGE_MANAGER=()
NODE_PACKAGE_MANAGER_NAME=""

detect_node_package_manager() {
    local project_root=""

    if declare -F get_project_root >/dev/null 2>&1; then
        project_root="$(get_project_root)"
    else
        project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
    fi

    if [[ -f "$project_root/pnpm-lock.yaml" ]]; then
        if command -v pnpm >/dev/null 2>&1; then
            NODE_PACKAGE_MANAGER=(pnpm)
            NODE_PACKAGE_MANAGER_NAME="pnpm"
            return 0
        fi

        if command -v corepack >/dev/null 2>&1; then
            NODE_PACKAGE_MANAGER=(corepack pnpm)
            NODE_PACKAGE_MANAGER_NAME="pnpm"
            return 0
        fi

        echo "Error: pnpm is required for this repository, but neither pnpm nor corepack is installed." >&2
        return 1
    fi

    if command -v npm >/dev/null 2>&1; then
        NODE_PACKAGE_MANAGER=(npm)
        NODE_PACKAGE_MANAGER_NAME="npm"
        return 0
    fi

    echo "Error: No supported Node.js package manager is installed." >&2
    return 1
}

node_install_dependencies() {
    if [[ ${#NODE_PACKAGE_MANAGER[@]} -eq 0 ]]; then
        detect_node_package_manager || return 1
    fi

    if [[ "$NODE_PACKAGE_MANAGER_NAME" == "pnpm" ]]; then
        "${NODE_PACKAGE_MANAGER[@]}" install
        return 0
    fi

    if [[ -f package-lock.json ]]; then
        "${NODE_PACKAGE_MANAGER[@]}" ci
    else
        "${NODE_PACKAGE_MANAGER[@]}" install
    fi
}

node_run_script() {
    local script_name="$1"
    shift

    if [[ ${#NODE_PACKAGE_MANAGER[@]} -eq 0 ]]; then
        detect_node_package_manager || return 1
    fi

    "${NODE_PACKAGE_MANAGER[@]}" run "$script_name" "$@"
}

node_exec() {
    if [[ ${#NODE_PACKAGE_MANAGER[@]} -eq 0 ]]; then
        detect_node_package_manager || return 1
    fi

    if [[ "$NODE_PACKAGE_MANAGER_NAME" == "pnpm" ]]; then
        "${NODE_PACKAGE_MANAGER[@]}" exec "$@"
        return 0
    fi

    npx "$@"
}
