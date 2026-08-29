# Phase 11 — Cost & Governance

## What's here

- `decision-cost-tooling.md` — why Kubecost is skipped (RAM budget) in favor
  of AWS-native Cost Explorer + Budgets, read this first.
- `terraform/` — per-service Budgets (EC2, S3) with multiple thresholds, and
  a free single-region CloudTrail trail with a lifecycle-managed S3 bucket.
- `scripts/governance-report.sh` — the actual "dashboard": a generated
  markdown report combining real billing data, the free-tier resource scan
  from Phase 1, Kyverno policy compliance from Phase 6, and recent CloudTrail
  events. Run it on a schedule (weekly is plenty) rather than build an
  always-on service for something you check occasionally.
- `scripts/update-iam-policy.sh` — pushes the CloudTrail permissions this
  phase adds to the Phase 1 IAM policy (managed policies need a new version,
  not an in-place edit).

## Order of operations

```bash
./scripts/update-iam-policy.sh   # grant CloudTrail permissions first

cd terraform
cp backend.hcl.example backend.hcl && cp terraform.tfvars.example terraform.tfvars
terraform init -backend-config=backend.hcl
terraform apply

cd ../scripts
./governance-report.sh
cat ../reports/governance-report-*.md
```

## On Phase 1's original budget alarm

You'll now have two sets of budget alerts: Phase 1's flat $1/month alarm,
and this phase's per-service EC2/S3 budgets. Both are harmless to keep (more
warnings, not fewer), but if the duplicate emails get annoying, remove the
Phase 1 one via `01-cloud-iam/scripts/teardown.sh` and rely on the more
granular per-service budgets from here on.

## Reports are gitignored on purpose

`reports/*.md` contains real account billing/audit data and is excluded from
git (see root `.gitignore`). Generate fresh ones locally whenever you need
one — don't commit them to a portfolio repo.
