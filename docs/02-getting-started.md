# Getting Started

## Prerequisites

**Accounts:**
- AWS account with Free Tier active (new-ish accounts get the clearest free
  tier; older accounts may have some free-tier allowances expired — check
  the AWS Console's Billing > Free Tier page before starting).
- GitHub account with a repo created (`devops-platform` or similar).

**Local tools** (install on your desktop, not in any cloud VM):

| Tool | Used from | Install check |
|---|---|---|
| AWS CLI v2 | Phase 1 onward | `aws --version` |
| Terraform >= 1.5 | Phase 2 onward | `terraform version` |
| Docker | Phase 3 onward | `docker --version` |
| kubectl | Phase 4 onward | `kubectl version --client` |
| Helm | Phase 4 onward | `helm version` |
| Git | Phase 0 onward | `git --version` |
| Velero CLI | Phase 9 only | `velero version --client-only` |
| An SSH key pair | Phase 4 onward | `ls ~/.ssh/id_ed25519.pub` (or generate one) |

You do **not** need any of these installed inside the k3s node itself except
what its own `user_data` script installs automatically.

## The fastest path to a working demo

If you just want to see the whole thing running end to end, in order:

```
Phase 0  → clone/init the repo, run bootstrap.sh on your desktop
Phase 1  → IAM user + MFA + budget alarm
Phase 2  → terraform apply the VPC
Phase 3  → build + scan + push the sample app to ECR
Phase 4  → terraform apply the k3s node, deploy the app via Helm
Phase 5  → wire up GitHub Actions OIDC + ArgoCD, push a commit, watch it deploy itself
```

That's the minimum for "a real app, built and deployed by a real pipeline,
on real cloud infrastructure I own." Everything from Phase 6 onward
(security, observability, alerting, reliability, networking, cost
governance, the portal) adds depth on top of that working core — see
[06-how-to-reduce-simplify.md](06-how-to-reduce-simplify.md) if you want to
stop there deliberately, or add phases back in gradually.

## First-time full setup — condensed sequence

Every phase's own `README.md` has the complete step-by-step. This is the
condensed version, useful as a checklist of "have I done this phase's setup
yet," with pointers to the fuller doc.

1. **Phase 0** — `00-foundations/scripts/bootstrap.sh` on your desktop.
   Push the initial repo structure to GitHub.
2. **Phase 1** — `01-cloud-iam/scripts/iam-bootstrap.sh`, then the manual
   MFA/console steps it prints, then `budget-alarm.sh`.
3. **Phase 2** — `02-iac/terraform/bootstrap` (state backend), then
   `02-iac/terraform/environments/dev` (the VPC).
4. **Phase 3** — `03-containers/scripts/build.sh`, `scan.sh`,
   `ecr-setup.sh`, `push.sh`.
5. **Phase 4** — `04-kubernetes/terraform` (the k3s node), then
   `04-kubernetes/scripts/get-kubeconfig.sh`, apply namespaces, Helm-deploy
   the app.
6. **Phase 5** — `05-cicd-gitops/terraform-oidc` (GitHub OIDC role), add the
   GitHub repo secret, install ArgoCD, apply the Application manifest.
7. **Phase 6** — Vault + Kyverno, per `06-secrets-security/README.md`.
8. **Phase 7** — Prometheus/Grafana/Loki, per `07-observability/README.md`.
9. **Phase 8** — Alertmanager, per `08-alerting/README.md`.
10. **Phase 9** — Velero + the DR drill, per `09-reliability/README.md`.
11. **Phase 10** — Ingress/cert-manager, per `10-networking/README.md`.
12. **Phase 11** — Cost Explorer/CloudTrail, per `11-cost-governance/README.md`.
13. **Phase 12** — the portal, per `12-developer-portal/README.md`.

## A note on "leaving the node running"

The k3s node is a `t3.micro`, and AWS Free Tier includes 750 EC2 hours/month
— enough for **one instance running continuously for a full month**. You do
not need to stop/start it between sessions on that basis alone. What *does*
need active management is anything **beyond** the single instance+its EBS
volume: NAT instances, extra EC2 instances, load balancers, and — per every
phase's honest RAM notes — how many in-cluster tools you run
*simultaneously* (see [06-how-to-reduce-simplify.md](06-how-to-reduce-simplify.md)).

Run `00-foundations/scripts/free-tier-guard.sh` at the end of any session
where you created AWS resources outside the standard node, to catch
anything left running that shouldn't be.

## Where things live, at a glance

```
devops-platform/
├── 00-foundations/      Linux/bash/git setup
├── 01-cloud-iam/        IAM user, budget alarm, VPC design doc
├── 02-iac/              Terraform state backend + VPC
├── 03-containers/       Sample app, Dockerfile, ECR, Trivy
├── 04-kubernetes/       k3s node, Helm chart, namespaces
├── 05-cicd-gitops/      GitHub Actions, OIDC, ArgoCD
├── 06-secrets-security/ Vault, Kyverno, SAST/SCA/DAST
├── 07-observability/    Prometheus, Grafana, Loki
├── 08-alerting/         Alertmanager, alert rules
├── 09-reliability/      Velero, DR drill, chaos scripts
├── 10-networking/       ingress-nginx, cert-manager
├── 11-cost-governance/  Cost Explorer, Budgets, CloudTrail
├── 12-developer-portal/ The static portal
└── docs/                You are here
```
