# Backups

Everything worth keeping ends up in one Backblaze B2 bucket
(`terraform/backblaze`), one restic repository per job.

```
K3s CronJobs ──hostPath──> /mnt/tank/backups/backblaze/<job>/ ─┐
other hosts ──rsync──────> /mnt/tank/backups/backblaze/<job>/ ─┼─ restic (pve, hourly) ─> b2:<bucket>:pve/<job>
ZFS datasets ──in place────────────────────────────────────────┘
```

- **Role:** `ansible/roles/restic`; jobs in `ansible/playbooks/backups.yml`
  (`restic_jobs`: name, repo path, paths). Retention 7 daily, 4 weekly, 12
  monthly. A run is killed after `restic_run_timeout` so a stalled upload can't
  block the timer forever.
- **Credentials:** `ansible/secrets/backups.yml` (B2 key from Terraform, restic
  password).
- **Heartbeat:** the backup script pushes Cron Jobs / Restic Backup B2 to Gatus
  only after every job succeeds; Gatus alerts after 25 hours without one.
- **In-cluster databases:**
  `k3s/resources/postgresql-config/backup-cronjob.yaml` dumps PostgreSQL daily
  and sends it to B2 with restic directly (its own heartbeat). Fleetlayer's
  CronJob writes integrity-checked SQLite copies to the host staging area.

## Restore

```bash
source /etc/restic/env   # on the Proxmox host
export RESTIC_REPOSITORY="b2:<bucket>:pve/<job>"
restic snapshots
restic restore latest --target /tmp/restore
```
