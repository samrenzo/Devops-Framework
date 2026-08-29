# How to Reduce & Simplify

## The core insight: this repo is a menu, not a monolith

Every phase from 6 onward is independently installable and independently
removable. Phases 0-5 are the foundation everything else sits on — those
aren't really optional if you want a working deployed app. Phases 6-12 are
genuinely additive capability, each with its own `teardown.sh`.

## Minimum viable subset

If you only want "a real app, on real infrastructure, deployed by a real
pipeline" — the smallest honest version of this platform — you need:

**Phases 0-5.** That's IAM, networking, the container, the cluster, and
GitOps. Nothing else is load-bearing for "this is a working, demoable
system." See [02-getting-started.md](02-getting-started.md)'s fast path.

Everything else is depth you add because you want to demonstrate (or
actually use) that specific capability — not because the app stops working
without it.

## Dependency map — what actually depends on what

Before removing a phase, check what points at it:

| Phase | Depended on by |
|---|---|
| 2 (VPC) | 4 (k3s node's subnet), 10 (SG rules reference the VPC's SG) |
| 4 (k3s) | Everything 5-12 — they all install *into* this cluster |
| 5 (ArgoCD) | Nothing else strictly requires it — you could `helm install` by hand instead, losing GitOps but keeping the app running |
| 6 (Vault) | Only the app's optional `vault.enabled` initContainer — safe to remove, app runs fine with `vault.enabled: false` |
| 6 (Kyverno) | Nothing depends on it existing — it only *rejects* things, doesn't provide a service anything calls |
| 7 (Prometheus) | 8 (Alertmanager runs as part of the same Helm release) |
| 9 (Velero) | Nothing — purely additive |
| 10 (ingress-nginx, cert-manager) | 12 (portal's Ingress) — remove Phase 10 and the portal falls back to needing its own NodePort/port-forward |
| 11 (Cost/CloudTrail) | Nothing — pure AWS-side addition |

**Practical implication:** Phases 6, 7+8, 9, 11 are each safe to skip or
remove independently. Phase 10 removal affects Phase 12's access method but
not its existence. Phase 5 removal turns deployment back into a manual
`helm upgrade` — fine for a demo, loses the "it deploys itself" story.

## Reducing RAM further (beyond what each phase already trims)

In priority order — cut these first if the node is still tight:

1. **Run one of {Vault, Kyverno, observability stack, ingress+cert-manager}
   at a time**, not all simultaneously. This is already the standing
   guidance in every phase's README since Phase 6 — it's the single biggest
   lever.
2. **Drop Loki** (`07-observability/loki`) if you don't need log search —
   Prometheus + Grafana alone cover metrics, which is most of the value.
3. **Drop cert-manager**, keep ingress-nginx with plain HTTP — you lose the
   TLS demo but keep real Ingress routing, which is most of Phase 10's
   value.
4. **Reduce Prometheus retention further** (`server.retention` in
   `07-observability/prometheus/values.yaml`) — 6h is already short; 2h
   frees a little more.
5. **Scale ArgoCD's `applicationset-controller` and `notifications-controller`
   to zero** if you're not using either feature — same pattern already
   applied to `dex`/`redis` in the install script.

## A single "tear down everything" sequence

No combined script exists deliberately — tearing down 12 phases' worth of
infrastructure in one command is exactly the kind of blunt instrument that
causes accidental data loss. Do it phase by phase, newest first, reading
each teardown script's prompts:

```bash
12-developer-portal/scripts/teardown.sh
11-cost-governance/scripts/teardown.sh
10-networking/scripts/teardown.sh
09-reliability/velero/scripts/teardown.sh
08-alerting/scripts/teardown.sh
07-observability/scripts/teardown.sh
06-secrets-security/kyverno/scripts/teardown.sh
06-secrets-security/vault/scripts/teardown.sh
05-cicd-gitops/scripts/teardown.sh
04-kubernetes/scripts/teardown.sh   # destroys the node - everything above is already gone with it anyway
02-iac/terraform/scripts/teardown.sh
01-cloud-iam/scripts/teardown.sh
```

In practice, destroying the Phase 4 node destroys everything installed
*inside* the cluster (5-8, parts of 9-10, 12) in one step, since they're all
just workloads on that one node. The explicit teardowns above matter most
for things that live **outside** the cluster: S3 buckets, IAM policies,
CloudTrail, Budgets — those persist even after the node is gone, and are
what actually costs money if forgotten.

## What "simplify" should never mean

Don't remove the honest `decision-*.md` files even if you remove the phase
they document. A repo that shows "I considered Kubecost, here's why I
didn't install it" is more valuable, not less, than one where Kubecost was
simply never mentioned. The decision record is worth keeping regardless of
what's currently deployed.
