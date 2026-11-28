#!/usr/bin/env bash
# Replace this repo's placeholder site values with your own, everywhere,
# including the k3s/ manifests that can't read config/site.yaml.
#
# Usage: scripts/rename-site.sh <home_domain> <domain> <git_repo_url> [tailnet]
#   e.g. scripts/rename-site.sh home.mydomain.net mydomain.net \
#          git@git.mydomain.net:me/homelab.git tail1234.ts.net
#
# Review the result with `git diff` before committing. IP addresses, 1Password
# vault names and the other values in VARIABLES.md are not touched.
set -euo pipefail
cd "$(dirname "$0")/.."

home_domain="${1:?home domain, e.g. home.mydomain.net}"
domain="${2:?apex domain, e.g. mydomain.net}"
repo_url="${3:?git repo URL for Argo CD}"
tailnet="${4:-}"

python3 - "$home_domain" "$domain" "$repo_url" "$tailnet" <<'PY'
import os
import re
import subprocess
import sys

home_domain, domain, repo_url, tailnet = sys.argv[1:5]
try:
    files = subprocess.run(['git', 'ls-files'], check=True, capture_output=True, text=True).stdout.split()
except (OSError, subprocess.CalledProcessError):
    files = [os.path.join(d, f) for d, _, fs in os.walk('.') if '.git' not in d.split(os.sep) for f in fs]

subs = [
    ('git@git.example.com:example-org/server-iac-example.git', repo_url),
    ('home-example-com', home_domain.replace('.', '-')),
    (r'home\\.example\\.com', re.escape(home_domain).replace('\\.', '\\\\.')),
    ('home.example.com', home_domain),
    ('example.com', domain),
]
if tailnet:
    subs.append(('example-tailnet.ts.net', tailnet))

skip = {'LICENSE', 'NOTICE', 'scripts/rename-site.sh'}
for path in files:
    if path.lstrip('./') in skip or not os.path.isfile(path):
        continue
    try:
        text = open(path, encoding='utf-8').read()
    except UnicodeDecodeError:
        continue
    new = text
    for old, repl in subs:
        new = new.replace(old, repl)
    if new != text:
        open(path, 'w', encoding='utf-8').write(new)
        print(f'updated {path}')
PY

echo "Done. Review with: git diff"
