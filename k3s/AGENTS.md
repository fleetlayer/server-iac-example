# K3s cluster

The cluster runs in one privileged LXC (`terraform/proxmox/k3s-cluster.tf`) and
is reconciled by Argo CD from this directory. See
[docs/skills/argocd.md](../docs/skills/argocd.md).

**No ad-hoc commands.** Never configure an app with `kubectl exec`,
`kubectl apply` or a manual `curl`. Provisioning is a Job (PostSync hook) or an
init container; credentials are `ExternalSecret`s backed by 1Password.

## Layout

```
k3s/
├── apps/<name>/                 # Helm apps (helm-apps ApplicationSet)
│   ├── application.yaml         # name, namespace, repoURL, chart, version, values
│   └── values.yaml              # Helm values ONLY: no other files here
├── resources/<name>-config/     # Raw manifests / kustomizations (config-resources ApplicationSet)
├── helm-apps-applicationset.yaml
└── config-resources-applicationset.yaml
```

## Conventions

- Ingress is Traefik `IngressRoute`s on `websecure` with the wildcard secret
  `home-example-com-tls` (`resources/traefik-config/README.md` has a template
  for services outside the cluster).
- Add an authentication middleware only to services without their own login.
- New Helm repos go in `helm-repos.yaml` (both sections), or
  `scripts/validate/k3s.sh` fails.
- Every CronJob pushes a Gatus heartbeat on success.
- Validate with `./scripts/validate/k3s.sh` (helm lint, template, kubeconform
  with the CRD schemas in `scripts/validate/crd-schemas`, kube-linter, conftest
  policy).
