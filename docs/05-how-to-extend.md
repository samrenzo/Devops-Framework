# How to Extend

## Adding a new microservice

The sample app is a template, not a special case. To add a second service:

1. **Copy the pattern from `03-containers/`**: new folder, its own
   Dockerfile (multi-stage, non-root), its own `app/` with a `/healthz`,
   `/readyz`, and `/metrics` endpoint if you want Prometheus/Grafana to pick
   it up automatically.
2. **New ECR repo**: copy `03-containers/scripts/ecr-setup.sh`, change the
   repo name. Remember immutable tags — see the troubleshooting doc if you
   hit `ImageTagAlreadyExists`.
3. **New Helm chart**: copy `04-kubernetes/helm/sample-app/`, rename, adjust
   `values.yaml` (image repo, ports, resource requests — keep these small,
   you're still sharing the same node's RAM budget).
4. **New CI job**: add a second `build-scan-push`-style job block to
   `.github/workflows/ci.yml`, gated on `paths:` for the new service's
   folder so unrelated changes don't rebuild it. Give it its own IAM policy
   statement in `05-cicd-gitops/terraform-oidc/github-oidc.tf` scoped to the
   new ECR repo only — don't broaden the existing one.
5. **New ArgoCD Application**: copy
   `05-cicd-gitops/argocd/application-dev.yaml`, point `path:` at the new
   Helm chart.
6. **Prometheus discovery is automatic** if you added the same
   `prometheus.io/scrape` annotations pattern from
   `04-kubernetes/helm/sample-app/templates/deployment.yaml` — no
   Prometheus config changes needed.
7. **RAM check**: two Flask apps is still small (~60-120Mi total), but this
   is the point where you should re-run through
   [06-how-to-reduce-simplify.md](06-how-to-reduce-simplify.md)'s "what's
   running simultaneously" exercise — the free-tier ceiling doesn't move.

## Adding staging/prod environments for real

The namespaces and ResourceQuotas for `staging` and `prod` already exist
(Phase 4) but nothing deploys into them yet. To actually use them:

1. Duplicate `05-cicd-gitops/argocd/application-dev.yaml` as
   `application-staging.yaml` / `application-prod.yaml`, changing
   `destination.namespace` and pointing `helm.valueFiles` at environment-
   specific values files (e.g. `values-staging.yaml` with a different image
   tag pinning strategy — staging might track `main` automatically, prod
   might require a manual ArgoCD sync approval instead of
   `automated: {}`).
2. Consider a promotion workflow: CI pushes to `dev` automatically (current
   behavior), but promoting `dev`'s tested image tag to `staging`/`prod`
   becomes a deliberate action (a script that bumps the tag in the
   environment-specific values file and opens a PR, rather than every merge
   auto-deploying everywhere).
3. **Reality check for a single-node setup**: three environments sharing
   one t3.micro's resources means each `ResourceQuota` (already sized small
   in Phase 4) gets even tighter. This is a legitimate place to say "this is
   where I'd add nodes" rather than force three real environments onto one
   1GB box.

## Scaling beyond free tier — mapping every "skipped" decision to its upgrade path

Every phase that skipped a heavier tool documented why in a
`decision-*.md`. Here's the direct map from "what we skipped" to "what you'd
turn on with a real budget":

| Skipped | Decision doc | What you'd do with more budget |
|---|---|---|
| EKS | `04-kubernetes/decision-k3s-vs-eks.md` | Migrate the Helm chart as-is to an EKS cluster; IRSA replaces the ECR pull-secret CronJob and the Velero node-role pattern |
| Vault HA | `06-secrets-security/vault/design-decisions.md` | Switch `server.dev.enabled` to `server.ha.enabled` with Raft storage across 3+ nodes, add auto-unseal via AWS KMS |
| Chaos Mesh | `09-reliability/decision-reliability-scope.md` | Install it for scheduled, repeatable chaos experiments instead of the manual scripts |
| Service mesh | `10-networking/decision-mesh-and-tls.md` | Once you have 3+ services talking to each other, Linkerd is the lighter starting point |
| Real Let's Encrypt TLS | `10-networking/decision-mesh-and-tls.md` | Flip `public_demo = true` in `10-networking/terraform`, own a domain, apply `letsencrypt-issuer.yaml.example` |
| Kubecost | `11-cost-governance/decision-cost-tooling.md` | Install it once you have multiple teams/namespaces needing real chargeback, not just one app |
| Backstage | `12-developer-portal/decision-backstage-vs-lightweight.md` | Once there are multiple real services needing a proper catalog + scaffolding, not just links |
| Multi-node HA | (implicit throughout) | Add worker nodes to the k3s cluster (`k3s agent` joining the existing server), or move to EKS with a real node group |

## Adding a tool that wasn't covered at all

General pattern used consistently throughout this repo — follow it for
anything new:

1. **Write the decision first.** Even a short one: what does this tool do,
   why do you want it, what will it cost in RAM, what's the free-tier-safe
   way to install it (trimmed resources, single replica, no persistence
   unless necessary).
2. **New numbered or sub-numbered folder** if it's a new phase-scale
   addition, or a subfolder of the relevant existing phase if it extends
   something already there.
3. **Helm values file with `resources.requests`/`limits` set explicitly** —
   every single tool in this repo has these; an unbounded pod is the fastest
   way to take down a free-tier node.
4. **An install script, idempotent, checking `KUBECONFIG` is set** — copy
   the pattern from any existing `install-*.sh`.
5. **A `teardown.sh`.** Every phase has one. This isn't optional politeness
   — it's what makes the "run one thing at a time" RAM strategy workable.
6. **Update `docs/04-phase-reference.md`** with the new entry, and the root
   `README.md` phase checklist.
