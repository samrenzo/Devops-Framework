# Phase 9 — Reliability (Backup, DR, Chaos)

## What's here

- `decision-reliability-scope.md` — read this first. Defines precisely what
  "DR" means for a single free-tier node (rebuild, not failover) and why
  Velero here is resource-only, not full PV-snapshot backup.
- `velero/` — S3-backed Kubernetes-resource backups, authenticating via the
  k3s node's existing IAM role (no static credentials), daily Schedule.
- `dr-drill.md` — a runbook that actually destroys the node and walks
  through full rebuild, so recovery is proven, not assumed.
- `chaos/` — two small, targeted scripts (pod kill, resource exhaustion)
  proving self-healing and resource limits work, without an always-on chaos
  controller (RAM budget - see decision doc).

## Order of operations

```bash
cd velero/terraform
cp backend.hcl.example backend.hcl && cp terraform.tfvars.example terraform.tfvars
terraform init -backend-config=backend.hcl && terraform apply

cd ../scripts
./install-velero.sh <backup-bucket-name> <region>
./backup-now.sh
kubectl apply -f ../schedules/daily-schedule.yaml

# chaos experiments (baseline self-healing, resource protection):
cd ../../chaos
./pod-kill-experiment.sh
./resource-exhaustion-experiment.sh

# the real test - actually run the DR drill (see dr-drill.md for full steps):
# terraform destroy in 04-kubernetes/terraform, then rebuild following the runbook
```

## What to actually record after running this phase

For portfolio purposes, the specific numbers matter more than "it works":

- Pod-kill recovery time (from `pod-kill-experiment.sh` output)
- Full DR drill duration, start to `/healthz` responding again
- Whether the resource-exhaustion experiment was rejected at admission or
  OOMKilled at runtime (both are "working as intended," but which one
  happened tells you where your safety margin actually is)

These numbers, plus the honest scope limitations in the decision doc, are
more credible in an interview than an unqualified "we have full DR."
