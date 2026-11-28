# 1Password

1Password is the only secret store. Files in this repo hold references
(`op://<vault>/<item>/<field>`), never values.

## Vaults

| Vault            | Used by                                                                     |
| ---------------- | --------------------------------------------------------------------------- |
| `infrastructure` | Terraform, Ansible, External Secrets (config/site.yaml `onepassword.vault`) |
| `agents`         | The agents VM's service account, nothing else (`onepassword.agents_vault`)  |

## How each layer reads secrets

- **Ansible:** `ansible/run_playbook.sh <playbook> --secrets common,k3s` runs
  `inject_secrets.sh`, which `op inject`s `ansible/secrets/<name>.yml` into a
  0600 temp file passed as `--extra-vars`, deleted on exit. The wrappers in
  `scripts/ansible/` pass the right files.
- **Terraform:** each module's `.envrc` exports `TF_VAR_*` through `op inject`;
  `terraform/run_terraform.sh` runs Terraform under `direnv exec`. Terraform
  writes the credentials it creates back with `onepassword_item`.
- **Kubernetes:** External Secrets Operator with a `ClusterSecretStore` backed
  by 1Password Connect (`k3s/resources/external-secrets-config`). The Connect
  server's credentials are put in place by `playbooks/k3s_lxc.yml`.

## Auth

`scripts/shared/onepassword.sh` tries, in order: `OP_SERVICE_ACCOUNT_TOKEN`
(env, `OP_SERVICE_ACCOUNT_TOKEN_FILE` or `~/.config/op/service-account-token`),
a Connect server (`OP_CONNECT_HOST`/`OP_CONNECT_TOKEN`), then the desktop app's
sign-in for `OP_ACCOUNT`. A service account means no prompts, which is what
unattended agents need.

## Rules

- Never print a secret's value (`op read` into a variable or a file, not the
  terminal).
- `no_log: true` on every Ansible task that handles one.
- Item names are kebab-case; field names match what the code reads.
