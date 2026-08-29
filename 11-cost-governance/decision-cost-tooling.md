# Cost & Governance tooling — why not Kubecost

Kubecost is the standard answer for in-cluster cost allocation (cost per
namespace, per pod, showback/chargeback). Its own docs recommend roughly
2 CPU / 4GB RAM for the free tier of the tool itself - four times the total
RAM on our t3.micro node, before anything else scheduled on it.

## What we use instead

| Need | Kubecost would give | What we use, free, AWS-native |
|---|---|---|
| "What am I spending?" | Cost breakdown by namespace/pod | AWS Cost Explorer API (`ce get-cost-and-usage`) - real billing data, by service, no estimation |
| "Warn me before I overspend" | Budget alerts inside the dashboard | AWS Budgets (Phase 1, extended this phase with per-service thresholds) |
| "Who changed what in AWS?" | Not Kubecost's job | AWS CloudTrail (management events, free - one trail per account) |
| "Is my cluster following policy?" | Not Kubecost's job either | Kyverno PolicyReports (Phase 6) - already running, already collecting this |

## The honest trade-off

We lose per-pod/per-namespace cost *attribution* inside Kubernetes (e.g.
"the `dev` namespace cost $X this month"). For a single free-tier node
running one small app, that granularity wouldn't tell you much anyway -
almost all cost on this project comes from the EC2 instance hours
themselves, not from workload-level differences. Cost Explorer's
service-level breakdown (EC2 vs S3 vs data transfer) answers the question
that actually matters at this scale. If this were a multi-tenant cluster
with many teams sharing one bill, Kubecost's attribution would become worth
its RAM cost - naming that boundary clearly is the point of this doc.
