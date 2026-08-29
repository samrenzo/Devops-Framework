# DR Drill Runbook

Run this periodically (not just once) - a DR plan you haven't rehearsed
recently is unreliable. This drill deliberately destroys the node to prove
recovery, rather than assuming it would work.

## Before you start

Take a fresh backup so the drill tests realistic recovery, not a stale one:
```bash
./velero/scripts/backup-now.sh
```

## Step 1 — Destroy the node (simulating total loss)

```bash
cd 04-kubernetes/terraform
terraform destroy -auto-approve
```

At this point: no k3s, no ArgoCD, no app, no observability stack, no Vault.
Total loss, deliberately, for the drill to mean something.

## Step 2 — Rebuild the node from IaC

```bash
terraform apply -auto-approve
# wait ~2-3 min for user-data's k3s install to complete
```

## Step 3 — Reconnect and reapply the foundational manifests

```bash
cd ../scripts
./get-kubeconfig.sh <new_node_public_ip>
export KUBECONFIG=$(pwd)/../kubeconfig
kubectl get nodes   # confirm Ready

kubectl apply -f ../manifests/namespaces.yaml
```

## Step 4 — Reinstall ArgoCD, reapply the Application (this brings the app back)

```bash
cd ../../05-cicd-gitops
./argocd/scripts/install-argocd.sh
kubectl apply -f argocd/application-dev.yaml
kubectl -n argocd get application sample-app-dev   # watch for Synced/Healthy
```

**Checkpoint:** the app should now be running again, pulled straight from Git
with no manual `helm install` - this is the GitOps recovery path from the
decision doc, and it's the fastest part of the whole drill.

## Step 5 — Reinstall Velero, restore anything not already covered by Git

```bash
cd ../09-reliability/velero
./scripts/install-velero.sh <backup-bucket-name> <region>
velero backup get                          # confirm your pre-drill backup is visible
velero restore create --from-backup <backup-name>
velero restore describe <restore-name>     # confirm status: Completed
```

## Step 6 — Reinstall the rest, per each phase's own install script

```bash
cd ../../06-secrets-security && ./vault/scripts/install-vault.sh && ./vault/scripts/configure-vault.sh
cd ../07-observability && ./prometheus/scripts/install-prometheus.sh && ./grafana/scripts/install-grafana.sh && ./loki/scripts/install-loki.sh
cd ../08-alerting && ./scripts/install-alerting.sh
```

## Step 7 — Verify end-to-end

- `curl http://<new_node_ip>:30080/healthz` → `{"status": "ok"}`
- Grafana dashboard shows fresh metrics (new pod, new hostname label)
- Fire a test alert (`08-alerting/scripts/fire-test-alert.sh`) → confirms
  Slack/email delivery survived the rebuild

## What this drill actually proves (and doesn't)

**Proves:** the entire platform can go from "AWS account with nothing in it"
to "fully running, observable, alerting, policy-enforced" using only what's
committed to Git plus a documented sequence of scripts. No tribal knowledge,
no manual clicking required.

**Doesn't prove:** zero-downtime recovery (there was total downtime, by
design - one node), or that Vault secrets survived (they didn't - dev mode,
documented limitation). Record how long the full drill actually took you -
that number is itself useful portfolio/interview material ("full DR rebuild
takes approximately N minutes on a single free-tier node").
