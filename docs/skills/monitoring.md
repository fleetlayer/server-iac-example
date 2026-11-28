# Monitoring, logs and alerts

## Metrics

kube-prometheus-stack (`k3s/apps/kube-prometheus-stack`): Prometheus (15 days,
20 GB), Alertmanager, Grafana. Extra scrape jobs: the Proxmox host's node
exporter (`proxmox-host`) and the agents VM (`agents-vm`). The PVE exporter on
the host is scraped through
`k3s/resources/monitoring/pve-exporter-external.yaml`. Dashboards for the host,
ZFS and Gatus are ConfigMaps in `k3s/resources/monitoring-config/`.

## Logs

Loki (`k3s/apps/loki`, chunks on its own volume) with Promtail in the cluster
(`k3s/apps/promtail`) and on hosts (`ansible/roles/promtail`, pushing to
`https://loki.home.example.com` with basic auth). Hosts ship only the systemd
journal; drop noisy lines per host with `promtail_journal_drop_expressions`.

## Alerts

Rules live in `k3s/resources/monitoring/` (PrometheusRule objects): Proxmox
guests and host, ZFS pool health, the agents VM, Gatus, CronJobs that stop
succeeding. Alertmanager routes everything except `info` to Matrix
`#infrastructure-alerts` ([../services/matrix.md](../services/matrix.md)).

## Gatus

`k3s/apps/gatus` at `https://status.home.example.com`.

- **Endpoints:** HTTP/TCP/DNS checks of the platform.
- **External endpoints (heartbeats):** every scheduled job POSTs
  `.../api/v1/endpoints/<group>_<name>/external?success=true` with its bearer
  token only after its work succeeded; `heartbeat.interval` sets how long
  silence is allowed.
- Gatus exposes results as metrics, and `GatusCheckFailing`
  (`k3s/resources/monitoring/gatus-alerts.yaml`) turns any failing check or
  missed heartbeat into an Alertmanager alert.

## Adding something that runs in the background

Give it a heartbeat or a health check in the same change, and make the check
fail the way the thing really fails: check the work it does (its last successful
run), not just that its process is up.
