# Phase Reference — Quick Lookup

One block per phase: what it does, the commands you'll actually type, where
its files live, and roughly how much RAM it costs at runtime (relevant
because of the shared 1GB t3.micro budget — see
[06-how-to-reduce-simplify.md](06-how-to-reduce-simplify.md)).

---

### Phase 0 — Foundations
**What:** Repo scaffold, Git branching model, bootstrap/hardening script,
free-tier guard script.
**RAM cost:** none (runs on your desktop / any box, not the k3s node).
**Key commands:**
```bash
sudo 00-foundations/scripts/bootstrap.sh
00-foundations/scripts/free-tier-guard.sh
```
**Files:** `00-foundations/scripts/`

---

### Phase 1 — Cloud & IAM
**What:** Least-privilege IAM user, MFA, budget alarm, VPC design doc.
**RAM cost:** none (AWS account config, not cluster resources).
**Key commands:**
```bash
01-cloud-iam/scripts/iam-bootstrap.sh
EMAIL="you@example.com" 01-cloud-iam/scripts/budget-alarm.sh
```
**Files:** `01-cloud-iam/`
**Teardown:** `01-cloud-iam/scripts/teardown.sh` (budget only — IAM user stays)

---

### Phase 2 — Infrastructure as Code
**What:** Terraform remote state (S3 + DynamoDB), the VPC (public/private
subnets, IGW, SGs).
**RAM cost:** none (AWS networking, no compute yet).
**Key commands:**
```bash
cd 02-iac/terraform/bootstrap && terraform init && terraform apply   # once, ever
cd 02-iac/terraform/environments/dev
terraform init -backend-config=backend.hcl && terraform apply
```
**Files:** `02-iac/terraform/`
**Teardown:** `02-iac/terraform/scripts/teardown.sh`

---

### Phase 3 — Containers
**What:** The sample Flask app, multi-stage Dockerfile, ECR repo (immutable
tags), Trivy scanning.
**RAM cost:** ~30-60Mi per running container (small Flask + gunicorn).
**Key commands:**
```bash
03-containers/scripts/build.sh v1
03-containers/scripts/scan.sh v1
03-containers/scripts/ecr-setup.sh
03-containers/scripts/push.sh v1
docker compose up --build   # local test without ECR
```
**Files:** `03-containers/`
**Teardown:** `03-containers/scripts/teardown.sh` (deletes the ECR repo)

---

### Phase 4 — Kubernetes
**What:** k3s on a t3.micro, Helm chart for the app, namespaces + resource
quotas, ECR pull-secret refresh.
**RAM cost:** k3s system components ~150-250Mi baseline; the app pod itself
~30-60Mi.
**Key commands:**
```bash
cd 04-kubernetes/terraform && terraform apply
04-kubernetes/scripts/get-kubeconfig.sh <node_ip>
export KUBECONFIG=$(pwd)/04-kubernetes/kubeconfig
kubectl apply -f 04-kubernetes/manifests/namespaces.yaml
helm install sample 04-kubernetes/helm/sample-app -n dev
04-kubernetes/scripts/refresh-ecr-secret.sh dev
```
**Files:** `04-kubernetes/`
**Teardown:** `04-kubernetes/scripts/teardown.sh` (destroys the whole node)

---

### Phase 5 — CI/CD & GitOps
**What:** GitHub Actions (OIDC auth, lint/test/build/scan/push), ArgoCD
syncing the Helm chart from Git.
**RAM cost:** ArgoCD trimmed ~150-250Mi total across its components.
**Key commands:**
```bash
cd 05-cicd-gitops/terraform-oidc && terraform apply   # then add the role ARN as a GitHub secret
05-cicd-gitops/argocd/scripts/install-argocd.sh
kubectl apply -f 05-cicd-gitops/argocd/application-dev.yaml
05-cicd-gitops/argocd/scripts/get-argocd-password.sh
```
**Files:** `05-cicd-gitops/`, `.github/workflows/ci.yml` (repo root)
**Teardown:** `05-cicd-gitops/scripts/teardown.sh`

---

### Phase 6 — Secrets & Security
**What:** Vault (dev mode, Kubernetes auth), Kyverno (policy-as-code),
SAST/SCA/DAST gates in the pipeline.
**RAM cost:** Vault ~100-200Mi, Kyverno ~100-150Mi — **often needs to run
alone**, not alongside observability, on a 1GB node.
**Key commands:**
```bash
06-secrets-security/vault/scripts/install-vault.sh
06-secrets-security/vault/scripts/configure-vault.sh
06-secrets-security/kyverno/scripts/install-kyverno.sh
kubectl apply -f 06-secrets-security/kyverno/policies/
```
**Files:** `06-secrets-security/`
**Teardown:** `vault/scripts/teardown.sh`, `kyverno/scripts/teardown.sh`

---

### Phase 7 — Observability
**What:** Prometheus (plain chart, not the Operator), Grafana
(dashboard-as-code), Loki+Promtail. App exposes `/metrics`.
**RAM cost:** ~300-450Mi combined, trimmed.
**Key commands:**
```bash
07-observability/prometheus/scripts/install-prometheus.sh
07-observability/grafana/scripts/install-grafana.sh
07-observability/loki/scripts/install-loki.sh
```
**Files:** `07-observability/`
**Teardown:** `07-observability/scripts/teardown.sh`

---

### Phase 8 — Alerting
**What:** Alertmanager (enabled on the Phase 7 Prometheus release), alert
rules on app + cluster metrics, Slack/email routing.
**RAM cost:** ~64-100Mi on top of Phase 7 (same Prometheus release).
**Key commands:**
```bash
cp 08-alerting/secrets.yaml.example 08-alerting/secrets.yaml   # fill in webhook
08-alerting/scripts/install-alerting.sh
08-alerting/scripts/fire-test-alert.sh
08-alerting/scripts/trigger-real-alert.sh <node_ip>
```
**Files:** `08-alerting/`
**Teardown:** `08-alerting/scripts/teardown.sh`

---

### Phase 9 — Reliability
**What:** Velero (resource-only backups to S3, node IAM role auth), a DR
drill runbook, chaos scripts.
**RAM cost:** Velero controller ~50-100Mi.
**Key commands:**
```bash
cd 09-reliability/velero/terraform && terraform apply
09-reliability/velero/scripts/install-velero.sh <bucket> <region>
09-reliability/velero/scripts/backup-now.sh
09-reliability/chaos/pod-kill-experiment.sh
```
**Files:** `09-reliability/`
**Teardown:** `velero/scripts/teardown.sh`; see `dr-drill.md` for the full rebuild runbook

---

### Phase 10 — Networking, Ingress & Service Mesh
**What:** ingress-nginx (hostNetwork), cert-manager (self-signed by
default), SG rules for 80/443.
**RAM cost:** ingress-nginx ~90-180Mi, cert-manager ~150-250Mi across its
three deployments — **the single heaviest phase**.
**Key commands:**
```bash
cd 10-networking/terraform && terraform apply
10-networking/ingress-nginx/scripts/install-ingress-nginx.sh
10-networking/cert-manager/scripts/install-cert-manager.sh
10-networking/ingress/apply-ingress.sh <node_ip>
```
**Files:** `10-networking/`
**Teardown:** `10-networking/scripts/teardown.sh`

---

### Phase 11 — Cost & Governance
**What:** Per-service AWS Budgets, CloudTrail, a generated governance
report (cost + free-tier scan + Kyverno compliance + audit events).
**RAM cost:** none (all AWS-side + a script, no cluster component).
**Key commands:**
```bash
11-cost-governance/scripts/update-iam-policy.sh
cd 11-cost-governance/terraform && terraform apply
11-cost-governance/scripts/governance-report.sh
```
**Files:** `11-cost-governance/`
**Teardown:** `11-cost-governance/scripts/teardown.sh`

---

### Phase 12 — Developer Portal
**What:** One static HTML page (nginx:alpine), linking every tool/runbook/
decision doc, with a best-effort live health check on the app.
**RAM cost:** ~20-32Mi (the lightest phase in the whole project).
**Key commands:**
```bash
12-developer-portal/scripts/deploy-portal.sh <node_ip> <github_repo_url>
```
**Files:** `12-developer-portal/`
**Teardown:** `12-developer-portal/scripts/teardown.sh`
