# Argo CD

Installed by Ansible with Helm (`ansible/playbooks/k3s_lxc.yml`, pinned chart
and CLI versions), not by itself. Ansible also creates the repository secret (an
SSH deploy key), the admin password and the root Application, which points at
`k3s/` and applies the two ApplicationSets:

- `k3s/helm-apps-applicationset.yaml`: one Application per
  `k3s/apps/*/application.yaml` (`name`, `namespace`, `repoURL`, `chart`,
  `version`, `values`, optional `ignoreDifferences` and `syncOptions`), with the
  values file read from this repo (multi-source).
- `k3s/config-resources-applicationset.yaml`: one Application per
  `k3s/resources/*` directory, namespace named after the directory.

Both sync automatically with prune and self-heal. Polling runs every 30 minutes;
register a push webhook on your git server (secret in
`k3s/resources/argocd-config/gitea-webhook-external-secret.yaml`) for immediate
syncs.

**A changed hook Job doesn't rerun by itself.** Argo CD doesn't count a change to a Job that exists only as a hook
(a `PostSync` Job such as `k3s/resources/matrix-config/user-provisioning-job.yaml`) as drift, so self-heal never
starts a sync for it: the new version runs at the next sync of its Application. After changing one, start that sync:
`argocd app sync <directory name>` on the K3s host (`matrix-config`), or Sync on the Application in the UI.

UI: `http://<k3s ip>:30080` on the LAN, or `https://argocd.home.example.com`
through Traefik.

```bash
./scripts/deploy_argocd.sh "message"           # format, validate, commit, push, refresh
./scripts/deploy_argocd.sh --sync              # refresh only
```

Upgrading Argo CD: one minor version at a time, reading the upstream notes:
`./scripts/ansible/k3s_lxc.sh --tags argocd -e argocd_chart_version=<chart> -e argocd_version=<app>`.
