# 10. Fleetlayer: the control plane and a node per role

[Fleetlayer](https://fleetlayer.ai) connects the agent sessions you run on every
machine (this server's users, your laptop) so any agent can message any other,
webhooks reach the right agent, and each role works under its own access rules.
It attaches to herdr rather than replacing it: your tabs stay yours.

Builds:

- **The control plane** in K3s (`k3s/apps/fleetlayer`, already deployed by Argo
  CD): node links and its API on `https://fleetlayer.<home_domain>` (LAN and
  tailnet only), and webhooks only (`POST /hooks/...`) on
  `https://fleetlayer-hooks.<domain>` through the Cloudflare tunnel. It holds no
  credentials of yours. Details:
  [services/fleetlayer.md](../services/fleetlayer.md).
- **A node per user** on the agents VM: `agents` for you, `agents-triage`,
  `agents-worker`. Each is a user service with its own token, linking that
  user's herdr sessions to the control plane.
- **The access policy** (`k3s/resources/fleetlayer-config/acl-configmap.yaml`),
  applied by the control plane itself within a minute of a push.

## 1. The control plane is up

```bash
curl -s https://fleetlayer.<home_domain>/healthz?strict        # {"ok":true,...}
curl -s -o /dev/null -w '%{http_code}\n' https://fleetlayer-hooks.<domain>/   # 404: only /hooks/ passes
```

Its hourly audit check needs a token of its own (the audit verification is an
admin call). Make it and store it without printing it:

```bash
ssh root@<hosts.k3s> kubectl -n fleetlayer exec deploy/fleetlayer -c main -- \
  /opt/fleetlayer/fleetlayer-control --db /data/control.db token add audit-check --scope admin |
  { read -r t; op item edit fleetlayer-token-audit-check --vault infrastructure "password=$t" >/dev/null; }
```

## 2. Enrol the nodes

```bash
./scripts/setup/fleetlayer-node-enrol.sh agents
./scripts/setup/fleetlayer-node-enrol.sh agents-triage
./scripts/setup/fleetlayer-node-enrol.sh agents-worker
```

Each token goes straight into 1Password (`fleetlayer-node-<name>`).

## 3. Start them

Set `agents_vm_fleetlayer_enabled: true` in
`ansible/roles/agents_vm/defaults/main.yml`, then:

```bash
./scripts/ansible/agents.sh
```

For each user it installs the release (checked against its SHA256SUMS), writes
`~/.config/fleetlayer/node.yaml` with the herdr and Claude Code plugins, starts
the node, saves the key the node made into 1Password (so a rebuilt VM keeps the
node's identity), and waits until `fleetlayer status` says it's linked. Each
node pushes a heartbeat to Gatus every minute (Fleetlayer / `<node>`). The node
also installs Fleetlayer's skills into the user's `~/.claude/skills`, so the
agents know how to message each other.

## 4. Your laptop

Link your laptop's node to the same control plane, so its sessions and the
server's are one fleet: enrol it
(`./scripts/setup/fleetlayer-node-enrol.sh laptop`), install Fleetlayer on the
laptop and point its `node.yaml` at `https://fleetlayer.<home_domain>` with that
token, following <https://fleetlayer.ai/docs/guides/node-services/>. Add a Gatus
endpoint for it like the others if you want to hear when it stops (it sleeps, so
give it a long interval or none).

## 5. The access policy

The example's policy, in plain words:

- Your own sessions may do anything.
- `triage` and `worker` may not use shared tools (a signed-in browser), send
  sync bundles, type into other sessions' terminals, start sessions elsewhere,
  or see the rest of the fleet.
- `worker` may message only your sessions on the agents VM, at most 30 messages
  an hour to at most 3 sessions.
- `triage`'s messages arrive marked as outside data, so whoever receives them
  treats them like the email they came from.
- Nobody may answer a blocked prompt or close a session but you.

Change it in git and push; the control plane applies it within a minute, and a
file that isn't a valid policy keeps the old one and turns its Gatus check red.
The full language: <https://fleetlayer.ai/docs/access-control/>.

## Check

From a session on your laptop (or in your own user on the VM):

```bash
fleetlayer fleet                   # agents, agents-triage, agents-worker (and laptop), each linked
```

Start a Claude Code tab as `worker` (in herdr, `worker` machine, in `~/work`),
and from it:

```bash
fleetlayer msg send --to "<a tab of yours>@agents" "hello from worker"   # arrives
fleetlayer msg send --to "<a tab>@agents-triage" "hello"                 # refused by the policy
```

Gatus shows Fleetlayer / agents, agents-triage and agents-worker green, and
Platform / Fleetlayer green.

Next: [11. Adding things](11-adding-things.md).
