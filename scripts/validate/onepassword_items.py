#!/usr/bin/env python3
"""Checks that config/onepassword-items.yaml lists every 1Password item and
field the repository reads: op:// references in ansible/, terraform/ and
scripts/, and the remoteRef key/property pairs of ExternalSecrets in k3s/.

Exits 1 and names each reference that isn't in the list, so a new secret can't
be added without telling scripts/setup/onepassword-items.sh about it."""

import pathlib
import re
import sys

import yaml

root = pathlib.Path(__file__).resolve().parents[2]
site = yaml.safe_load((root / "config/site.yaml").read_text())
vault = site["onepassword"]["vault"]
listed = yaml.safe_load((root / "config/onepassword-items.yaml").read_text())["items"]


def known(item, field):
    spec = listed.get(item)
    if spec is None:
        return False
    if spec == "terraform" or field is None:
        return True
    return field in spec


problems = []

# op://vault/item/field, where a field may contain spaces ("public key")
op_ref = re.compile(r"op://([^/\s\"']+)/([^/\s\"']+)/([^\"'\n]+?)[\"']?\s*$")
for base in ("ansible", "terraform", "scripts"):
    for path in (root / base).rglob("*"):
        if not path.is_file() or path.suffix in {".json", ".py"} or "crd-schemas" in path.parts:
            continue
        try:
            text = path.read_text()
        except UnicodeDecodeError:
            continue
        for n, line in enumerate(text.splitlines(), 1):
            for m in op_ref.finditer(line):
                v, item, field = m.group(1), m.group(2), m.group(3).strip().rstrip('"\'')
                if v != vault:
                    continue
                if not known(item, field):
                    problems.append(f"{path.relative_to(root)}:{n}: op://{v}/{item}/{field} is not in config/onepassword-items.yaml")

# ExternalSecrets: remoteRef { key, property }
for path in (root / "k3s").rglob("*.yaml"):
    for doc in yaml.safe_load_all(path.read_text()):
        if not isinstance(doc, dict) or doc.get("kind") != "ExternalSecret":
            continue
        spec = doc.get("spec", {})
        refs = [d.get("remoteRef", {}) for d in spec.get("data", []) or []]
        refs += [d.get("extract", {}) for d in spec.get("dataFrom", []) or []]
        for ref in refs:
            item, field = ref.get("key"), ref.get("property")
            if item and not known(item, field):
                problems.append(f"{path.relative_to(root)}: {item}/{field or '*'} is not in config/onepassword-items.yaml")

for p in problems:
    print(f"❌ {p}")
if problems:
    sys.exit(1)
print("✅ config/onepassword-items.yaml lists every 1Password item the repository reads")
