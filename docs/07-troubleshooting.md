# Troubleshooting

Organized by phase. Find the phase that owns the broken component, then the
symptom. Each entry: **Symptom → Likely cause → Fix.**

## General / cross-cutting

**Symptom:** `terraform apply` hangs, or errors with something about a
state lock.
**Cause:** A previous run didn't finish cleanly (Ctrl-C, network drop), and
the DynamoDB lock table (Phase 2) still holds the lock.
**Fix:**
```bash
terraform force-unlock <LOCK_ID>   # the ID is printed in the error message
```
Only do this if you're sure no other `apply`/`plan` is genuinely still
running.

**Symptom:** Pods getting `OOMKilled`, node feels sluggish, `kubectl`
commands time out.
**Cause:** Too many tools running simultaneously on the 1GB t3.micro — this
is the single most common issue in this entire project, discussed honestly
in every phase from 6 onward.
**Fix:** `free -h` on the node via SSH to confirm. Tear down whichever
tool you're not actively demoing — see
[06-how-to-reduce-simplify.md](06-how-to-reduce-simplify.md).

**Symptom:** `kubectl` says `connection refused` or `Unable to connect to
the server`.
**Cause:** Either `KUBECONFIG` isn't exported in this shell, or the node's
public IP changed (e.g. after a `terraform destroy`/`apply` cycle — Elastic
IPs aren't used, so the public IP is not stable across node recreation).
**Fix:**
```bash
export KUBECONFIG=/path/to/devops-platform/04-kubernetes/kubeconfig
# if the node was recreated, re-run:
04-kubernetes/scripts/get-kubeconfig.sh <new_node_public_ip>
```

**Symptom:** A Terraform `destroy` for one phase fails because another
phase's resources depend on it (e.g. can't delete a Security Group because
a rule from a later phase's Terraform state still references it).
**Cause:** Later phases (5, 9, 10, 11) reference earlier phases' resources
via `data` sources rather than owning them — destroying the earlier
resource while the later one's state still exists leaves a dangling
reference.
**Fix:** Tear down in reverse phase order (see
[06-how-to-reduce-simplify.md](06-how-to-reduce-simplify.md)'s teardown
sequence) — newest phase first.

## Phase 1 — Cloud & IAM

**Symptom:** `aws sts get-caller-identity --profile devops-platform` fails
with `Unable to locate credentials`.
**Cause:** `aws configure --profile devops-platform` was never run, or was
run without `--profile`.
**Fix:** Re-run `aws configure --profile devops-platform` with the access
key generated in the IAM bootstrap's manual steps.

**Symptom:** Commands fail with `AccessDenied`, even though the user
exists.
**Cause:** The action isn't in `devops-platform-policy.json` yet — this
policy is intentionally least-privilege and gets extended phase by phase
(e.g. CloudTrail permissions were added in Phase 11).
**Fix:** Check which phase's policy update you might have skipped. If it's
a genuinely new need, add a scoped statement and push a new policy version:
`11-cost-governance/scripts/update-iam-policy.sh` is a reusable pattern for
this.

## Phase 2 — Infrastructure as Code

**Symptom:** `terraform init -backend-config=backend.hcl` fails with
`bucket does not exist`.
**Cause:** `backend.hcl` still has the placeholder bucket name from
`backend.hcl.example`, or the bootstrap `terraform apply` was never run.
**Fix:** Confirm the bucket exists (`aws s3 ls | grep devops-platform`),
copy its real name into `backend.hcl`.

**Symptom:** S3 bucket name rejected at creation — `BucketAlreadyExists`.
**Cause:** S3 bucket names are globally unique across *all* AWS accounts,
not just yours — someone else already has that name.
**Fix:** Add more randomness to the name in `terraform.tfvars` (the
`-CHANGE-ME-12345` suffix pattern used throughout this repo is a hint to do
exactly this).

## Phase 3 — Containers

**Symptom:** `docker push` fails with `ImageTagAlreadyExists`.
**Cause:** The ECR repo has `IMMUTABLE` tags (Phase 3's deliberate choice)
and you're re-pushing the same tag (commonly `v1` reused across test runs).
**Fix:** Use a new tag (`v2`, or the git SHA, as CI does automatically) —
this is enforcing good practice ("always know exactly which build is
running where"), not a bug to route around.

**Symptom:** Trivy scan fails the build on a HIGH/CRITICAL finding.
**Cause:** Working as intended — the pipeline is designed to block on
fixable vulnerabilities.
**Fix:** Check if a newer base image or dependency version fixes it; if
it's a false positive or genuinely unfixable right now, that's a real
judgment call to document, not silently ignore.

## Phase 4 — Kubernetes

**Symptom:** `kubectl get nodes` shows the node `NotReady` for a long time
after `terraform apply`.
**Cause:** The `user_data` k3s install script is still running — can take
1-3 minutes on a t3.micro's modest CPU.
**Fix:** Wait, then check `sudo journalctl -u k3s` on the node via SSH if
it's still not ready after ~5 minutes.

**Symptom:** Pod stuck in `ImagePullBackOff`.
**Cause 1:** The ECR pull secret expired (tokens last ~12 hours, and
without a running Phase 5/6 CronJob refreshing it, it goes stale).
**Fix:** `04-kubernetes/scripts/refresh-ecr-secret.sh dev` manually, or
confirm the CronJob (`05-cicd-gitops/argocd/ecr-secret-refresh-cronjob.yaml`)
is actually deployed and running.
**Cause 2:** The image tag in `values.yaml` doesn't exist in ECR (e.g.
manually edited to a typo).
**Fix:** `aws ecr describe-images --repository-name devops-platform/sample-app`
to confirm what tags actually exist.

**Symptom:** Pod `Pending` forever.
**Cause:** ResourceQuota in the namespace is exhausted (Phase 4's quotas
are intentionally small).
**Fix:** `kubectl describe resourcequota -n dev` to see used vs. hard
limits; free up room (delete an old pod/deployment) or, if this is
deliberate load, that's the quota doing its job — see
[06-how-to-reduce-simplify.md](06-how-to-reduce-simplify.md).

## Phase 5 — CI/CD & GitOps

**Symptom:** GitHub Actions fails at the "Configure AWS credentials" step
with something like `Not authorized to perform sts:AssumeRoleWithWebIdentity`.
**Cause 1:** The `AWS_GHA_ROLE_ARN` (or similarly named) repo secret wasn't
set, or has a typo.
**Fix:** Re-check Settings → Secrets and variables → Actions.
**Cause 2:** The OIDC trust policy's `sub` condition doesn't match — e.g.
you renamed the GitHub repo after setting `github_repo` in
`terraform.tfvars`.
**Fix:** Update the tfvars and `terraform apply` again.
**Cause 3:** GitHub rotated their OIDC thumbprint (has happened before).
**Fix:** The `terraform-oidc/github-oidc.tf` uses a dynamic `tls_certificate`
data source specifically to avoid this — confirm you're using that version,
not a hardcoded thumbprint.

**Symptom:** ArgoCD Application shows `OutOfSync` and never resolves, even
after a manual sync.
**Cause:** Usually a Helm templating error in the chart — ArgoCD renders
the chart server-side and a bad template silently produces invalid YAML.
**Fix:** `helm template 04-kubernetes/helm/sample-app` locally to see the
actual rendered output and find the error directly, faster than reading
ArgoCD's UI error truncation.

**Symptom:** ArgoCD UI unreachable at `:30443`.
**Cause:** Either the SG doesn't have that NodePort range open (check
Phase 4's SG allows 30000-32767 from your IP), or ArgoCD's pods aren't
Running yet.
**Fix:** `kubectl -n argocd get pods` to check status first.

## Phase 6 — Secrets & Security

**Symptom:** Vault commands fail with `Error making API request... 503`.
**Cause:** Vault dev mode lost its in-memory state, most commonly because
the pod restarted (OOM, node reboot) — dev mode has no persistence, by
design (see the phase's decision doc).
**Fix:** Re-run `configure-vault.sh` — you have to redo the setup, this is
the documented trade-off, not a bug.

**Symptom:** The app's Vault initContainer fails, pod never becomes Ready.
**Cause:** Usually the Vault Kubernetes auth role's
`bound_service_account_namespaces`/`bound_service_account_names` doesn't
match what's actually deployed (e.g. deployed to `staging` but the role
was only bound to `dev`).
**Fix:** Check `configure-vault.sh`'s role binding, or run the app without
Vault (`--set vault.enabled=false`) to unblock while debugging.

**Symptom:** A legitimate deployment is rejected with a Kyverno policy
error.
**Cause:** Working as intended if the pod genuinely lacks
`runAsNonRoot`/resource limits — check the error message, it names exactly
which rule failed.
**Fix:** Fix the manifest to comply (that's the point), or if this is a
deliberate test, that's `test-bad-pod.yaml`'s whole purpose.

## Phase 7 — Observability

**Symptom:** Grafana dashboard panels show "No data."
**Cause 1:** Prometheus isn't actually scraping the app — check
`prometheus.io/scrape` annotations are present on the pod (`kubectl get pod
<pod> -n dev -o yaml | grep prometheus.io`).
**Fix:** Confirm the annotation exists; if it was added after the pod was
already running, the pod needs to restart to pick it up.
**Cause 2:** Grafana's Prometheus datasource URL is wrong.
**Fix:** Check `07-observability/grafana/values.yaml`'s datasource URL
matches the actual Prometheus Service name/namespace.

**Symptom:** Loki shows no logs for a namespace.
**Cause:** Promtail is a DaemonSet — if it crashed or was never scheduled
(resource pressure), nothing ships.
**Fix:** `kubectl -n observability get pods -l app=promtail`.

## Phase 8 — Alerting

**Symptom:** Test alert fired but nothing arrives in Slack.
**Cause 1:** Webhook URL in `secrets.yaml` is wrong or the Slack app/
webhook was deleted.
**Fix:** Regenerate the webhook, update `secrets.yaml`, re-run
`install-alerting.sh`.
**Cause 2:** `secrets.yaml` was never actually applied — check it's
included in the `helm upgrade` command's `-f` flags.
**Fix:** Re-run `08-alerting/scripts/install-alerting.sh`, which includes
all the right `-f` flags in order.

**Symptom:** Real alert condition is true (e.g. genuinely high error rate)
but Alertmanager shows it as `inactive`, not `firing`.
**Cause:** The rule's `for:` duration hasn't elapsed yet (e.g.
`SampleAppHighErrorRate` needs the condition true for a full 2 minutes
first — this is intentional, to avoid alerting on single-request blips).
**Fix:** Wait, or check Prometheus's `/alerts` page to see it sitting in
`pending`, which confirms it's working, just not done waiting yet.

## Phase 9 — Reliability

**Symptom:** `velero backup create` succeeds but shows `PartiallyFailed`.
**Cause:** Almost always a resource Velero couldn't access — check
`velero backup describe <name> --details` for exactly which object failed.
**Fix:** Common cause: a namespace excluded incorrectly, or an object with
a webhook that rejected Velero's restore-time dry-run.

**Symptom:** Velero can't write to S3 — `AccessDenied`.
**Cause:** The IAM policy attached to the node role (Phase 9's Terraform)
wasn't applied, or the bucket name in the install command doesn't match
what Terraform actually created.
**Fix:** `aws iam list-role-policies --role-name devops-platform-k3s-node-role`
to confirm the policy is attached; double check the bucket name.

**Symptom:** DR drill's Step 4 (ArgoCD reinstall) — the Application shows
`Unknown` or errors immediately.
**Cause:** The Ingress/cert-manager (Phase 10) or Vault (Phase 6) install
scripts weren't re-run yet, and the Helm chart references something that
doesn't exist yet (e.g. `vault.enabled: true` with no Vault running).
**Fix:** Follow the DR drill's step order — it's sequenced deliberately;
skipping ahead surfaces exactly this kind of error.

## Phase 10 — Networking, Ingress & Service Mesh

**Symptom:** `curl` to the nip.io hostname gets connection refused or times
out.
**Cause 1:** The Security Group doesn't actually have 80/443 open yet (the
Phase 10 Terraform wasn't applied, or `public_demo` is false and you're
testing from a different network/IP than the one in `my_ip_cidr`).
**Fix:** Re-run `curl -s ifconfig.me` and compare to what's in
`terraform.tfvars`; your IP may have changed since Phase 4/2.
**Cause 2:** ingress-nginx isn't actually bound (`hostNetwork: true` pod
not Running).
**Fix:** `kubectl -n ingress-nginx get pods -o wide`, confirm it's on the
node and Running.

**Symptom:** `nginx` returns a plain 404 for every path.
**Cause:** No Ingress resource matches the request's Host header — usually
means `apply-ingress.sh` was run with the wrong IP, or DNS (nip.io) hasn't
propagated (rare, nip.io is normally instant).
**Fix:** `kubectl get ingress -n dev -o yaml` and check the `host:` field
matches exactly what you're curling.

**Symptom:** cert-manager's `Certificate` resource never reaches
`READY=True`.
**Cause:** Usually the ClusterIssuer chain isn't fully ready yet (the
self-signed bootstrap issuer → CA certificate → CA issuer sequence takes a
moment on first install).
**Fix:** `kubectl describe certificate devops-platform-ca -n cert-manager`
for the actual event log; give it another minute if events show it's still
processing.

## Phase 11 — Cost & Governance

**Symptom:** `governance-report.sh`'s Cost Explorer section is empty or
errors.
**Cause:** Cost Explorer data has up to a 24-hour lag, especially on new
accounts with little billing history yet.
**Fix:** Not a bug — wait a day and re-run, especially right after account
creation.

**Symptom:** `terraform apply` for CloudTrail fails with `AccessDenied`.
**Cause:** `update-iam-policy.sh` wasn't run before the Terraform apply —
the base Phase 1 policy never had CloudTrail permissions.
**Fix:** Run it (as an admin/root session, since the `devops-platform-user`
itself can't grant itself new permissions), then retry.

## Phase 12 — Developer Portal

**Symptom:** The health pill always shows "unreachable" even though the
app is actually up.
**Cause:** Browser blocked the cross-origin request outright (rare with
`no-cors` mode, but can happen with strict browser privacy settings) — or
the app genuinely is unreachable from wherever you're viewing the portal
(e.g. viewing from a different network than `my_ip_cidr` allows).
**Fix:** Directly `curl https://sample-app.<ip>.nip.io/healthz` from the
same machine to isolate whether it's the app or the browser/network.

**Symptom:** Portal shows old links/content after updating `index.html`.
**Cause:** `deploy-portal.sh` wasn't re-run — the ConfigMap is a snapshot
taken at deploy time, not a live mount of the repo file.
**Fix:** Re-run `deploy-portal.sh` after any edit to `portal/index.html`.
