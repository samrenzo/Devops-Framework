# Phase 5 — CI/CD & GitOps

## The full loop

1. You push code to `03-containers/app/`.
2. GitHub Actions (`.github/workflows/ci.yml`) lints, tests, builds, scans with
   Trivy (blocks on HIGH/CRITICAL), and pushes the image to ECR — authenticated
   via OIDC federation, no static AWS keys in GitHub Secrets.
3. The same pipeline run commits the new image tag into
   `04-kubernetes/helm/sample-app/values.yaml` and pushes to `main`.
4. ArgoCD (watching that path in Git) detects the diff and syncs it into the
   cluster automatically — `prune: true` and `selfHeal: true` mean the cluster
   state is always forced back to match Git, even if someone runs a manual
   `kubectl edit`.

This is the actual definition of GitOps: **Git is the source of truth, not the
cluster.** If you want to know what's running in prod, you read the repo — you
don't need `kubectl` access at all.

## Extending to staging/prod (environment promotion)

This phase ships only `application-dev.yaml` to keep the initial setup small.
The pattern to extend it:

1. Copy `application-dev.yaml` → `application-staging.yaml`, change:
   - `metadata.name` → `sample-app-staging`
   - `spec.destination.namespace` → `staging`
   - `spec.source.targetRevision` → a `staging` branch, or a Git tag pattern
2. Promotion becomes: merge `main` → `staging` branch (via PR) once dev looks
   good, then `staging` → a release tag for `prod`. Each environment's
   ArgoCD Application watches a different ref, so promotion is a Git
   operation (merge/tag), not a deploy operation.
3. This is also where you'd typically add a manual approval gate for prod
   (ArgoCD supports sync windows / manual sync for exactly this).

## Prerequisites before running this phase

- Phase 4's k3s cluster running, `KUBECONFIG` exported.
- The GitHub OIDC IAM role (`terraform-oidc/`) applied, and its output ARN
  saved as a GitHub repo secret named `AWS_GHA_ROLE_ARN`
  (Settings → Secrets and variables → Actions → New repository secret).
- `application-dev.yaml`'s `repoURL` updated to your actual fork.
