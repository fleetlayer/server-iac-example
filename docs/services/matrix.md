# Matrix (alert destination)

Synapse runs in K3s (`k3s/apps/matrix-synapse`) for one job: receiving alerts.
Federation and registration are off; users are provisioned from git.

- **Users:** `k3s/resources/matrix-config/user-provisioning-job.yaml` (PostSync
  Job, `MANAGED_USERS_JSON`) creates `you` (admin) and `alerts-bot`; passwords
  come from 1Password through `users-externalsecret.yaml`.
- **Secrets:** registration shared secret, macaroon and form secrets and the
  database password in the 1Password item `matrix-synapse`
  (`external-secret.yaml`). The database is the shared PostgreSQL.
- **Alert path:** Alertmanager → `alertmanager-matrix`
  (`k3s/resources/monitoring-config/alertmanager-matrix.yaml`, which logs in as
  `alerts-bot` and resolves room aliases at start) → `#infrastructure-alerts`.
  Alertmanager's always-firing Watchdog goes to `#alert-heartbeat` every 30
  minutes: point a dead man's switch at it to know the alert path itself works.
- **Proxmox notifications** reach the same room through a basic-auth webhook
  (`pve-notify-ingress.yaml`, configured on the host by `playbooks/host.yml`).
- Create the rooms and invite `alerts-bot` once, from your Matrix client or a
  Job of your own.
