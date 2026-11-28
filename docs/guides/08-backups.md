# 08. Backups

Builds: the backup bucket and a restic key for it (`terraform/backblaze`), and
an hourly restic job on the Proxmox host that ships each staged backup to its
own repository in that bucket. Details:
[skills/backups.md](../skills/backups.md).

What's backed up out of the box:

| What                  | How it gets to the host                                                                              | Repository        |
| --------------------- | ---------------------------------------------------------------------------------------------------- | ----------------- |
| Fleetlayer's database | a CronJob writes an integrity-checked SQLite copy hourly to `/mnt/tank/backups/backblaze/fleetlayer` | `pve/fleetlayer`  |
| The cluster's volumes | in place: the `rpool/k3s/storage` dataset                                                            | `pve/k3s-storage` |
| PostgreSQL            | a CronJob dumps it daily and sends it with restic itself                                             | its own           |
| Terraform state       | already offsite, versioned, in its own bucket (guide 01)                                             | -                 |

Your git repository is the backup of everything else: any guest can be rebuilt
from it. What's left is data, and that's what the jobs above cover. Add your own
with one entry in `restic_jobs` (`ansible/playbooks/backups.yml`).

## 1. The bucket and its key

```bash
./terraform/run_terraform.sh backblaze init
./terraform/run_terraform.sh backblaze apply
```

Copy the outputs into the `backblaze-restic-credentials` item without printing
them:

```bash
cd terraform/backblaze && eval "$(direnv export bash)"
op item edit backblaze-restic-credentials --vault infrastructure \
  "bucket=$(terraform output -raw bucket_name)" \
  "username=$(terraform output -raw restic_key_id)" \
  "password=$(terraform output -raw restic_key)" >/dev/null
cd ../..
```

`restic_password` was generated in guide 02. **Person:** also copy it somewhere
outside this server and outside the vault's normal sync (a printed page, a
second password manager): without it the backups can't be read, and if the
server and your 1Password account are both gone, so is the password.

## 2. The backup job

```bash
./scripts/ansible/backups.sh
```

It installs restic, initialises each repository, and starts an hourly timer.
After every run in which all jobs succeed, it pushes the Gatus heartbeat "Cron
Jobs / Restic Backup B2"; 25 hours without one is an alert.

## Check

Run one now and restore from it:

```bash
./scripts/ansible/backups.sh -e restic_run_now=true
ssh root@<hosts.proxmox> 'journalctl -u restic-backup -n 20 --no-pager'    # each job "backup complete"
ssh root@<hosts.proxmox> '. /etc/restic/env; RESTIC_REPOSITORY="b2:<backblaze.bucket_name>:pve/fleetlayer" restic snapshots | tail -3'
```

The last command lists at least one snapshot. Then try a real restore of one
file to `/tmp/restore` (see [skills/backups.md](../skills/backups.md)): a backup
you've never restored from isn't one yet.

Gatus shows "Restic Backup B2" green.

Next: [09. The agents VM](09-agents-vm.md).
