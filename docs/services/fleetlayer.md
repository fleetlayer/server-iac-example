# Fleetlayer control plane

[Fleetlayer](https://github.com/fleetlayer/fleetlayer) connects agent machines:
a node per machine (or per Unix user) links to one control plane, which routes
messages, webhooks and events between sessions under an access policy. Its own
docs cover using it; this page covers how it runs here.

```
nodes (agents VM users, laptops) ─ wss ─> fleetlayer.home.example.com (Traefik, port 7600)
webhook senders ─> fleetlayer-hooks.example.com/hooks/… (Cloudflare Tunnel, port 7601)
```

- **App:** `k3s/apps/fleetlayer` (bjw-s app-template; one replica, `Recreate`,
  distroless uid 65532, read-only root). An init container fetches
  `fleetlayer-control` from the GitHub release and checks it against the
  release's SHA256SUMS, so there's no image to build; upgrade by changing the
  version and checksum together.
- **Nodes:** one per user on the agents VM (`agents`, `agents-<user>`),
  installed by `ansible/roles/agents_vm/tasks/fleetlayer.yml`, enrolled with
  `scripts/setup/fleetlayer-node-enrol.sh` (token in 1Password
  `fleetlayer-node-<name>`, key saved as `fleetlayer-node-<name>-key`).
- **Private port 7600:** node links, the read API, `/healthz`. LAN and tailnet
  only (`*.home.example.com` has no public DNS). The read API needs the admin
  token (1Password `fleetlayer-control`).
- **Public port 7601:** only `POST /hooks/<id>/<secret>` and `/healthz`, through
  cloudflared in the namespace (`terraform/cloudflare/fleetlayer_tunnel.tf`).
  Everything else gets a 404 at Cloudflare's edge, and a NetworkPolicy admits
  only cloudflared to that port.
- **Access policy:** `k3s/resources/fleetlayer-config/acl-configmap.yaml`,
  applied by the server itself within a minute of a change. The example gives
  the agent users fewer rights than your own sessions, and marks the triage
  agent's messages as untrusted.
- **Data:** SQLite on the `fleetlayer-data` volume. Backed up hourly with
  `VACUUM INTO` (integrity-checked) to the host's backup staging, then to B2 by
  restic.
- **Checks (Gatus):** Platform / Fleetlayer (`/healthz?strict`), Cron Jobs /
  Fleetlayer Backup, Cron Jobs / Fleetlayer Audit (the server verifies its
  tamper-evident audit chain hourly), and a heartbeat per node.
