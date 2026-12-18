#!/usr/bin/env bash
set -euo pipefail

# Source shared utilities
# shellcheck disable=SC1091
source "$(dirname "$0")/../shared/common.sh"

# Set environment variables for non-interactive operation
export DEBIAN_FRONTEND=noninteractive
export TZ=UTC
export TERM=xterm

log "$BLUE" "🔍 Checking if all required tools are already installed..."
if ./scripts/setup/verify.sh >/dev/null 2>&1; then
    log "$GREEN" "✅ All required tools are already installed!"
    exit 0
fi

log "$BLUE" "🔧 Some required tools are missing. Setting up system packages and tools..."

# Detect OS and package manager
OS=$(uname -s | tr '[:upper:]' '[:lower:]')
ARCH=$(uname -m)

# Convert arch to standard naming
case $ARCH in
    x86_64) ARCH="amd64" ;;
    arm64|aarch64) ARCH="arm64" ;;
    *) echo "❌ Unsupported architecture: $ARCH"; exit 1 ;;
esac

log "$BLUE" "📋 Detected: $OS/$ARCH"

log "$BLUE" "📦 Installing system packages and tools..."

# Try package manager first
if command -v brew >/dev/null 2>&1; then
    log "$BLUE" "🍺 Installing via Homebrew..."
    # Infrastructure validation and deployment tools
    # Used for: CI/CD, local validation, infrastructure deployment
    BREW_PACKAGES=(
        helm
        kubeconform
        yq
        kube-linter
        actionlint
        act
        ansible
        kustomize
        terraform
        tflint
        shellcheck
        jq
        conftest
    )

    NEEDED_PACKAGES=()
    for pkg in "${BREW_PACKAGES[@]}"; do
        # Any install counts (tflint comes from mise: Homebrew dropped it).
        if ! command -v "$pkg" >/dev/null 2>&1; then
            NEEDED_PACKAGES+=("$pkg")
        fi
    done
    if [[ ${#NEEDED_PACKAGES[@]} -gt 0 ]]; then
        log "$BLUE" "📦 Installing Homebrew packages: ${NEEDED_PACKAGES[*]}"
        brew install "${NEEDED_PACKAGES[@]}"
    else
        log "$GREEN" "✅ All Homebrew packages are already installed"
    fi
    
    log "$GREEN" "✅ Package manager installation completed successfully"
elif command -v apt-get >/dev/null 2>&1; then
    log "$BLUE" "🍺 Installing via apt-get..."
    sudo apt-get update
    sudo apt-get install -y \
        jq \
        ansible \
        shellcheck \
        python3-pip \
        curl \
        unzip

    # --- Always install yq (Mike Farah's YAML tool) ---
    if ! command -v yq >/dev/null 2>&1; then
        echo "Installing yq..."
        YQ_VERSION="v4.45.4"
        wget -qO /usr/local/bin/yq "https://github.com/mikefarah/yq/releases/download/${YQ_VERSION}/yq_linux_amd64"
        chmod +x /usr/local/bin/yq
    else
        echo "yq already installed."
    fi

    # --- Always install tflint ---
    if ! command -v tflint >/dev/null 2>&1; then
        echo "Installing tflint..."
        TFLINT_VERSION="v0.66.0"
        TFLINT_SHA256="22be11cadc25cd02401e94c0ccc91aa63467debb8485c2a755d98f4c0a9d1e2e"
        tmp=$(mktemp -d)
        curl -fsSL -o "$tmp/tflint.zip" "https://github.com/terraform-linters/tflint/releases/download/${TFLINT_VERSION}/tflint_linux_amd64.zip"
        echo "$TFLINT_SHA256  $tmp/tflint.zip" | sha256sum -c -
        unzip -q -o "$tmp/tflint.zip" -d "$tmp"
        sudo install -m 0755 "$tmp/tflint" /usr/local/bin/tflint
        rm -rf "$tmp"
    else
        echo "tflint already installed."
    fi

    # --- Always install terraform ---
    if ! command -v terraform >/dev/null 2>&1; then
        echo "Installing terraform..."
        TERRAFORM_VERSION="1.8.4"
        wget -qO /tmp/terraform.zip "https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}/terraform_${TERRAFORM_VERSION}_linux_amd64.zip"
        unzip -o /tmp/terraform.zip -d /tmp/
        sudo mv /tmp/terraform /usr/local/bin/
        rm /tmp/terraform.zip
    else
        echo "terraform already installed."
    fi

    # Install helm at the pinned release (HELM_VERSION in scripts/shared/common.sh), replacing any other version:
    # GitHub's runner image ships its own
    if ! helm version --short 2>/dev/null | grep -q "^v${HELM_VERSION}+"; then
        echo "Installing helm ${HELM_VERSION}..."
        tmp=$(mktemp -d)
        curl -fsSL -o "$tmp/helm.tar.gz" "https://get.helm.sh/helm-v${HELM_VERSION}-linux-amd64.tar.gz"
        echo "$HELM_SHA256  $tmp/helm.tar.gz" | sha256sum -c -
        tar -xzf "$tmp/helm.tar.gz" -C "$tmp" linux-amd64/helm
        sudo install -m 0755 "$tmp/linux-amd64/helm" /usr/local/bin/helm
        rm -rf "$tmp"
    else
        echo "helm ${HELM_VERSION} already installed."
    fi

    # Install kubeconform
    if ! command -v kubeconform >/dev/null 2>&1; then
        echo "Installing kubeconform..."
        curl -L https://github.com/yannh/kubeconform/releases/latest/download/kubeconform-linux-amd64.tar.gz | tar xz -C /tmp
        sudo mv /tmp/kubeconform /usr/local/bin/
    else
        echo "kubeconform already installed."
    fi

    # Install conftest
    if ! command -v conftest >/dev/null 2>&1; then
        echo "Installing conftest..."
        CONFTEST_VERSION="0.71.1"
        CONFTEST_SHA256="c3f6b2a753bd56e377a1e51a95ae3e057f926f2e9139f7d5b5dfbbaf810f7985"
        tmp=$(mktemp -d)
        curl -fsSL -o "$tmp/conftest.tar.gz" \
            "https://github.com/open-policy-agent/conftest/releases/download/v${CONFTEST_VERSION}/conftest_${CONFTEST_VERSION}_Linux_x86_64.tar.gz"
        echo "$CONFTEST_SHA256  $tmp/conftest.tar.gz" | sha256sum -c -
        tar -xzf "$tmp/conftest.tar.gz" -C "$tmp" conftest
        sudo install -m 0755 "$tmp/conftest" /usr/local/bin/conftest
        rm -rf "$tmp"
    else
        echo "conftest already installed."
    fi

    # Install kustomize
    if ! command -v kustomize >/dev/null 2>&1; then
        echo "Installing kustomize..."
        curl -s "https://raw.githubusercontent.com/kubernetes-sigs/kustomize/master/hack/install_kustomize.sh" | bash
        sudo mv kustomize /usr/local/bin/
    else
        echo "kustomize already installed."
    fi

    # Install kube-linter
    if ! command -v kube-linter >/dev/null 2>&1; then
        echo "Installing kube-linter..."
        curl -L https://github.com/stackrox/kube-linter/releases/latest/download/kube-linter-linux.tar.gz | tar xz -C /tmp
        sudo mv /tmp/kube-linter /usr/local/bin/
    else
        echo "kube-linter already installed."
    fi

    # Install actionlint
    if ! command -v actionlint >/dev/null 2>&1; then
        echo "Installing actionlint…"
        ACTIONLINT_VERSION="1.7.12"
        ACTIONLINT_SHA256="8aca8db96f1b94770f1b0d72b6dddcb1ebb8123cb3712530b08cc387b349a3d8"
        tmp=$(mktemp -d)
        curl -fsSL -o "$tmp/actionlint.tar.gz" \
            "https://github.com/rhysd/actionlint/releases/download/v${ACTIONLINT_VERSION}/actionlint_${ACTIONLINT_VERSION}_linux_amd64.tar.gz"
        echo "$ACTIONLINT_SHA256  $tmp/actionlint.tar.gz" | sha256sum -c -
        tar -xzf "$tmp/actionlint.tar.gz" -C "$tmp" actionlint
        sudo install -m 0755 "$tmp/actionlint" /usr/local/bin/actionlint
        rm -rf "$tmp"
    else
        echo "actionlint already installed."
    fi

    # Install act
    if ! command -v act >/dev/null 2>&1; then
        echo "Installing act..."
        curl -L https://github.com/nektos/act/releases/latest/download/act_Linux_x86_64.tar.gz | tar xz -C /tmp
        sudo mv /tmp/act /usr/local/bin/
    else
        echo "act already installed."
    fi

    log "$GREEN" "✅ Package manager installation completed successfully"
else
    log "$RED" "❌ Package manager installation failed or not available"
    log "$RED" "❌ Please install required tools manually:"
    log "$RED" "   - helm, yq, kubeconform, kube-linter, actionlint, ansible, ansible-lint, kustomize"
    if [[ "$OS" == "darwin" ]]; then
        log "$RED" "   - act (for local CI testing)"
    fi
    exit 1
fi

log "$GREEN" "✅ System packages and tools installation complete!"
