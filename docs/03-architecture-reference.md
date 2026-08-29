# Architecture Reference

See the interactive diagram shared at the top of this conversation for the
visual version of the deploy flow below — this document is its detailed,
text-searchable companion.

## The deploy flow, step by step

1. **Developer pushes code** to `main` (or opens a PR) affecting
   `03-containers/**`.
2. **GitHub Actions** (`.github/workflows/ci.yml`) triggers: lint (flake8) →
   test (pytest) → SAST (Bandit) → SCA (pip-audit) → build the Docker image
   → Trivy scan → (main only) authenticate to AWS via **OIDC** (no stored
   keys) → push to **ECR**, tagged with the git SHA (immutable tags) →
   auto-commit bumping the image tag in
   `04-kubernetes/helm/sample-app/values.yaml` → DAST (OWASP ZAP) against an
   ephemeral container in the runner.
3. **ArgoCD**, running inside the cluster, polls the Git repo and notices
   `values.yaml` changed. It syncs the new Helm release into the `dev`
   namespace automatically (`selfHeal: true` also reverts any manual
   `kubectl edit` back to what Git says).
4. **k3s** schedules the new pod: pulls the image from ECR using a
   Kubernetes `docker-registry` Secret refreshed by an in-cluster CronJob
   (no IRSA available on k3s, unlike EKS).
5. **Ingress (nginx)** routes `https://sample-app.<node-ip>.nip.io` to the
   pod's Service. TLS is terminated using a cert-manager-issued certificate
   (self-signed CA by default).
6. **The user** (or you, testing) hits the URL and gets a response.

Alongside this flow, at all times:
- **Prometheus** scrapes the pod's `/metrics` endpoint (annotation-based
  discovery, no ServiceMonitor CRDs).
- **Loki/Promtail** tail the pod's logs.
- **Alertmanager** evaluates rules against Prometheus's data and routes
  firing alerts to Slack/email.
- **Kyverno** validates every new pod against policy (non-root, resource
  limits) at admission time, before it's even scheduled.

## Namespaces

| Namespace | Purpose | Created in |
|---|---|---|
| `dev` / `staging` / `prod` | App environments, each with a ResourceQuota | Phase 4 |
| `argocd` | ArgoCD components | Phase 5 |
| `vault` | Vault (dev mode) | Phase 6 |
| `kyverno` | Kyverno admission controller | Phase 6 |
| `observability` | Prometheus, Grafana, Loki, Alertmanager | Phase 7/8 |
| `velero` | Velero backup controller | Phase 9 |
| `ingress-nginx` | Ingress controller | Phase 10 |
| `cert-manager` | cert-manager + its CRDs | Phase 10 |

## Ports and access patterns

| Service | How it's reached | Why |
|---|---|---|
| Sample app | `:30080` (NodePort) or `https://sample-app.<ip>.nip.io` (Ingress) | NodePort is the Phase 4 original; Ingress (Phase 10) is the "real" path |
| ArgoCD UI | `:30443` (NodePort, self-signed TLS) | No LB in free tier; NodePort is the pragmatic choice |
| Grafana / Prometheus / Alertmanager / Vault | `kubectl port-forward` only | Deliberately not exposed — internal operational tools, not end-user-facing |
| Developer portal | `https://portal.<ip>.nip.io` (Ingress) | The one thing meant to be shown to someone else |
| SSH to the node | Security Group locked to your IP `/32` | Never `0.0.0.0/0` by default anywhere in this project |

## AWS resource map (what Terraform state lives where)

| State key (in the shared S3 bucket) | Manages |
|---|---|
| (bootstrap, local state) | The state bucket + DynamoDB lock table themselves |
| `dev/vpc/terraform.tfstate` | VPC, subnets, IGW, route tables, base SGs (Phase 2) |
| `dev/k3s/terraform.tfstate` | The EC2 node, its IAM role, its SG (Phase 4) |
| `account/github-oidc/terraform.tfstate` | GitHub Actions OIDC provider + role (Phase 5) |
| `dev/velero/terraform.tfstate` | Velero's S3 bucket + IAM policy on the node role (Phase 9) |
| `dev/networking/terraform.tfstate` | The 80/443 SG rules (Phase 10) |
| `dev/cost-governance/terraform.tfstate` | Budgets + CloudTrail (Phase 11) |

Every state file lives in the **same** S3 bucket + DynamoDB table created
once in Phase 2's bootstrap — later phases don't create new backends, they
add new state *keys* within the existing one.

## Identity and credentials — where each thing gets its permissions

| Component | Auth mechanism | Why |
|---|---|---|
| You, running Terraform/kubectl locally | `devops-platform-user` IAM user + MFA | Phase 1's least-privilege principle |
| GitHub Actions pipeline | OIDC federation → short-lived STS token | No static keys stored as GitHub secrets |
| k3s node's own AWS calls (ECR pull, S3 for Velero) | EC2 instance IAM role via IMDSv2 | No static keys on the node either |
| Pods pulling from ECR | Kubernetes `docker-registry` Secret, refreshed every ~12h by a CronJob | k3s has no IRSA (that's an EKS-specific feature) |
| Pods reading Vault secrets | ServiceAccount JWT → Vault Kubernetes auth → scoped policy | Least-privilege, no static secret in the pod spec |

**The pattern to notice:** nothing in this entire platform uses a static,
long-lived AWS access key anywhere. Every single credential is either an IAM
role assumed via a trust relationship, or a token that expires and gets
refreshed. That's a deliberate, repeated architectural choice worth naming
explicitly if asked "how do you handle secrets/credentials?"
