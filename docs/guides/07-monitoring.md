# 07. Monitoring and alerts

Builds nothing new: Argo CD deployed it all in guide 06. This guide connects the
last pieces (the alert room, and an agent that hears alerts) and checks that a
failure really reaches someone.

What's running (details in [skills/monitoring.md](../skills/monitoring.md)):

- **Prometheus, Alertmanager, Grafana** (`k3s/apps/kube-prometheus-stack`),
  scraping the cluster, the Proxmox host (node and PVE exporters) and the agents
  VM. Alert rules: `k3s/resources/monitoring/`.
- **Loki and Promtail**: logs from the cluster, and the systemd journal from the
  host and guests.
- **Gatus** (`https://status.<home_domain>`): health checks of every service,
  and heartbeats from every scheduled job. A failing check or a missed heartbeat
  becomes an Alertmanager alert.
- **Matrix Synapse**: one job, receiving alerts. Alertmanager posts to
  `#infrastructure-alerts` through `alertmanager-matrix`; its always-firing
  Watchdog goes to `#alert-heartbeat` every 30 minutes, so you can tell the
  alert path itself works.

## 1. The alert rooms

**Person:** install a Matrix client (Element, on desktop and phone), and sign in
to `https://matrix.<home_domain>` as `you` with the password in the `matrix-you`
item. Then:

1. Create two rooms with the aliases `#infrastructure-alerts` and
   `#alert-heartbeat`.
2. Invite `@alerts-bot:matrix.<home_domain>` to both.

The bot resolves the rooms when it starts, so restart it once they exist (an
operation, not a configuration change):

```bash
ssh root@<hosts.k3s> 'kubectl -n monitoring rollout restart deploy/alertmanager-matrix'
```

## 2. An agent that hears alerts

An alert nobody acts on isn't worth sending. Have alerts reach an agent as well
as your phone: an infrastructure agent (a session on the agents VM, in your own
user or a role of its own) that investigates, fixes what it can in this
repository, and tells you what it couldn't.

Two ways:

- **Through Fleetlayer** (after guide 10): add a Fleetlayer webhook endpoint and
  a second Alertmanager receiver that posts to it; the control plane delivers
  each alert to the session you name. Fleetlayer's monitoring guide covers it:
  <https://fleetlayer.ai/docs/guides/monitoring/>.
- **Through Matrix**: any agent tool that reads a Matrix room. (The author uses
  a personal dashboard, Quietdeck, which reads the room and wakes an agent; it
  isn't part of this example.)

## 3. Grafana

`https://grafana.<home_domain>`, user `admin`, password in `grafana-admin`.
Dashboards for the host, ZFS and Gatus are provisioned from
`k3s/resources/monitoring-config/`.

## Check

Prove a failure reaches the room, end to end:

```bash
# A heartbeat that reports failure: Gatus marks it red and alerts within a minute or two
curl -fsS -X POST -H "Authorization: Bearer fleetlayer-backup" \
  "https://status.<home_domain>/api/v1/endpoints/cron-jobs_fleetlayer-backup/external?success=false&error=test"
```

Within a few minutes `#infrastructure-alerts` shows a Gatus alert for it. The
next successful backup run clears it (or post `success=true` the same way).
`#alert-heartbeat` gets the Watchdog every 30 minutes.

Also: `https://status.<home_domain>` shows every platform check green, and
Grafana's "Explore" with Loki returns lines for `{host="pve"}`.

Next: [08. Backups](08-backups.md).
