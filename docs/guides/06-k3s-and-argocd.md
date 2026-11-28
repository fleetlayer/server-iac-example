# 06. K3s and Argo CD

Builds: K3s in the `k3s-cluster` container, Argo CD, the secrets Argo CD and
External Secrets start from, and the root Application. From then on Argo CD
deploys everything under `k3s/` from your repository's `main` branch.

How `k3s/` is laid out (see [k3s/AGENTS.md](../../k3s/AGENTS.md)):

- `k3s/apps/<name>/application.yaml` names a Helm chart and version;
  `values.yaml` beside it holds its values. The `helm-apps` ApplicationSet makes
  one Application per folder.
- `k3s/resources/<name>-config/` holds plain manifests (ExternalSecrets,
  IngressRoutes, ConfigMaps, CronJobs). The `config-resources` ApplicationSet
  makes one Application per folder.
- Automated sync with prune and self-heal: git is the truth, and a hand change
  in the cluster is undone.

## 1. Install

First the Cloudflare side: your zone's records, and the tunnel that will carry
webhooks to Fleetlayer (its token lands in 1Password, where cloudflared in the
cluster reads it):

```bash
./terraform/run_terraform.sh cloudflare init
./terraform/run_terraform.sh cloudflare plan    # read it: it manages records in your zone
./terraform/run_terraform.sh cloudflare apply
```

`terraform/cloudflare/example_com.tf` holds example records (an apex and `www`
pointing at a GitHub Pages site): replace them with yours, or delete them,
before applying. Rename the file after your domain if you like.

Then the cluster:

```bash
git push                         # Argo CD reads main: your settings must be there first
./scripts/ansible/k3s_lxc.sh
```

The playbook installs K3s and the OpenEBS ZFS storage classes, installs Argo CD
with Helm, creates the repository secret (the `ssh-key-argo` deploy key) and the
1Password secrets External Secrets needs, then applies the root Application. It
also stores a non-expiring Argo CD API token for root on the container, so
`argocd` works there without signing in.

## 2. Wait for the platform

Argo CD now creates every app. The order sorts itself out: Applications whose
CRDs or secrets aren't there yet retry until they are. Expect 10 to 20 minutes
on a first run (image pulls). Watch it from the container:

```bash
ssh root@<hosts.k3s> 'argocd app list -o wide'
ssh root@<hosts.k3s> 'kubectl get pods -A | grep -vE "Running|Completed"'
```

The usual reasons an app stays unhealthy, and what to check:

| Symptom                                         | Likely cause                                                                                                             |
| ----------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------ |
| `ExternalSecret` not ready, `SecretSyncedError` | an item or field missing in 1Password (`scripts/setup/onepassword-items.sh check`), or 1Password Connect not running yet |
| Certificate stays `False`                       | the `cloudflare-api-token` can't edit the zone, or `home_domain` isn't under that zone                                   |
| Traefik's service has no external IP            | MetalLB's pool overlaps something on your LAN, or isn't in `networks.main`                                               |
| A chart fails to render                         | a placeholder `rename-site.sh` didn't cover: `grep -rn example k3s/`                                                     |

## 3. Point `*.home_domain` at Traefik

Internal names resolve to Traefik's MetalLB address (`hosts.traefik_lb`). Over
the tailnet, the split DNS from guide 03 sends `home_domain` queries to
`hosts.dns`. **Person:** on your router (or your LAN's DNS server), add a
wildcard record `*.<home_domain>` → `hosts.traefik_lb`. Many home routers can't
do wildcards: then add one record per name you use (`argocd`, `grafana`,
`status`, `fleetlayer`, `matrix`, `matrix-alerts`).

## 4. Optional: sync on push instead of every few minutes

Argo CD polls the repository every three minutes. For an instant sync, add a
webhook on your git server pointing at
`https://argocd.<home_domain>/api/webhook` with the `argocd-gitea-webhook`
secret. A GitHub webhook can't reach a tailnet-only address, so on GitHub leave
polling as it is.

## Check

```bash
ssh root@<hosts.k3s> 'argocd app list -o name | wc -l; argocd app list | grep -vc "Synced  *Healthy"'
# about 30 apps; the second number is 1 (the header line)
curl -sI https://argocd.<home_domain> | head -1        # HTTP/2 200, a valid certificate
curl -s https://status.<home_domain>/api/v1/endpoints/statuses | jq length   # Gatus answers
```

Next: [07. Monitoring and alerts](07-monitoring.md).
