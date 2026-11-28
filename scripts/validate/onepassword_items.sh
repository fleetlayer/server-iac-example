#!/usr/bin/env bash
# Every op:// reference and ExternalSecret is listed in config/onepassword-items.yaml
set -euo pipefail
exec python3 "$(dirname "$0")/onepassword_items.py"
