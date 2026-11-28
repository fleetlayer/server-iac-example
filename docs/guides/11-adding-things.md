# 11. Adding things, once it's built

The server is built. From now on every change is a commit to your copy of this
repository, applied by the tool that owns that layer, with its check in the same
change.

## A new agent role

A role is a Unix user with its own node. Five places, one commit:

1. `ansible/roles/agents_vm/defaults/main.yml`: an entry in `agents_vm_agents`
   (name, purpose, workdir, `op_token`, `user_units`).
2. `terraform/tailscale/acl.json`: the name in the `ssh` rule's `users`.
3. `k3s/resources/fleetlayer-config/acl-configmap.yaml`: what its node
   (`*@agents-<name>`) may do. Start from the most restrictive group that fits.
4. `k3s/apps/gatus/values.yaml`: a `Fleetlayer / agents-<name>` heartbeat
   endpoint, like the others.
5. If it needs secrets: what it reads, in a vault its service account can open,
   never the `infrastructure` vault.

Then:

```bash
./scripts/validate/all.sh && git commit -am "Agent role <name>" && git push
./terraform/run_terraform.sh tailscale apply
./scripts/setup/fleetlayer-node-enrol.sh agents-<name>
./scripts/ansible/agents.sh
```

**Person:** sign in Claude Code for the new user (guide 09, step 3), and
`herdr machine add <name>@agents` on the laptop.

Check: `fleetlayer fleet` lists `agents-<name>` linked, Gatus shows its
heartbeat green, and a message it isn't allowed to send is refused.

A role the agents mustn't be able to impersonate (a runner of approved actions,
an agent with wider grants) needs more than a user: give it a guest of its own
when its node's token must be out of reach of every process on the agents VM.

## A new service in K3s

1. `k3s/apps/<name>/application.yaml` (chart, repo, pinned version, namespace)
   and `values.yaml`, or plain manifests in `k3s/resources/<name>-config/`.
2. Its secrets: entries in `config/onepassword-items.yaml`, then
   `scripts/setup/onepassword-items.sh create`, and an `ExternalSecret`.
3. An `IngressRoute` on `<name>.<home_domain>` if people open it.
4. A Gatus endpoint for its health, and a heartbeat for any CronJob it adds.
5. If it keeps data: a backup (a CronJob that stages to the host, plus a
   `restic_jobs` entry), with its heartbeat.

`./scripts/deploy_argocd.sh "Add <name>"` formats, validates, commits, pushes
and asks Argo CD to sync.

Check: the Application is Synced and Healthy, its Gatus check is green, and (for
data) a restore works.

## A new guest

Follow [CONTAINER_SETUP_POLICY.md](../CONTAINER_SETUP_POLICY.md): its address in
`config/network.yaml`, a `terraform/proxmox/<name>.tf`, an inventory entry in
`ansible/inventory.py`, a playbook and a `scripts/ansible/<name>.sh`, promtail
and node exporter on it, and its checks.

## Moving a piece

Each piece keeps its state in one place, so it can move: Fleetlayer's control
plane is one SQLite volume (plus its admin token and audit key in 1Password); a
node is its `~/.config/fleetlayer/` (its key is in 1Password too). Fleetlayer's
docs cover moving a component with its identity intact:
<https://fleetlayer.ai/docs/guides/moving/>.

## Upgrades

- **Charts:** `./scripts/check-chart-versions.sh` lists newer versions; bump
  `version:` in the app's `application.yaml`, read the chart's changelog, push.
- **Fleetlayer:** change `VERSION` and `SHA256` in
  `k3s/apps/fleetlayer/values.yaml` and `agents_vm_fleetlayer_version` and its
  checksums in `ansible/roles/agents_vm/defaults/main.yml`, from the same
  release.
- **herdr:** `agents_vm_herdr_version` and its checksums, in step with the
  laptop.
- **The host and guests:** unattended security upgrades are on
  (`roles/security_updates`); `ansible/playbooks/upgrade.yml` does the rest in a
  window you choose.
