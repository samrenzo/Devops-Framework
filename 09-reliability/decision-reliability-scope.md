# Reliability: scope & trade-offs for a single free-tier node

## What "DR" means here, precisely

There is one node. If it dies, everything on it dies at the same moment:
k3s, ArgoCD, Vault, Prometheus/Grafana/Loki, Alertmanager, the app - all of
it. There is no failover, because there is nothing to fail over *to*.

So "disaster recovery" in this project means: **how fast, and how completely,
can we rebuild from nothing?** Not "how do we avoid downtime" - we can't,
with one node. This is worth stating explicitly rather than implying a
capability the architecture doesn't have.

## Two different recovery mechanisms, covering different things

| What broke | How it comes back |
|---|---|
| The app / its config | **GitOps (Phase 5).** ArgoCD reads `04-kubernetes/helm/sample-app` from Git and reconstructs it. Nothing to "restore" - it's declarative already. |
| Namespaces, quotas, Kyverno policies, alert rules, Grafana dashboards | **IaC + re-running install scripts.** Every one of these lives as a committed manifest or Helm values file in this repo (`04-kubernetes/manifests`, `06-secrets-security`, `07-observability`, `08-alerting`) - "restore" means re-run the phase's install script against a fresh node. |
| The EC2 node itself | **Terraform (Phase 4).** `terraform apply` in `04-kubernetes/terraform` recreates it from the same config, every time. |
| Vault's secrets (dev mode) | **Not recoverable - by design, see Phase 6.** Dev mode is in-memory; a real production Vault would use Raft/Consul storage + backups, which needs more RAM than we have. Any secret in Vault is re-entered manually after rebuild. This is a genuine, named limitation, not an oversight. |
| Anything created ad-hoc via `kubectl edit`/`kubectl create` and never committed | **Velero, if backed up before the loss.** This is the actual gap Velero fills - the stuff that ISN'T already captured as code somewhere else in this repo. |

## Why Velero backs up resources only, not PV data

Velero's PV snapshot feature needs a CSI driver with snapshot support. k3s's
default storage (`local-path-provisioner`) doesn't support this without
installing the AWS EBS CSI driver separately - more components, more RAM.
Given almost nothing in this project holds meaningful state in a PV (Vault is
in-memory by design, Prometheus/Loki have short retention and are themselves
disposable/rebuildable), we accept Kubernetes-object-level backups only and
name this limitation directly rather than half-implement PV snapshots.

## Why no Chaos Mesh / LitmusChaos

Both are legitimate, more complete chaos engineering tools, but both run
persistent controllers with meaningful RAM footprints on top of everything
else already competing for the t3.micro's 1GB. Instead, Phase 9 uses small,
targeted bash scripts (pod deletion, forced node replacement) that exercise
the same underlying failure modes - self-healing, alerting - without an
always-on controller. The trade-off: less repeatable/scheduled chaos testing,
more manual/occasional. Worth naming as a "what I'd add with more headroom"
answer in an interview.
