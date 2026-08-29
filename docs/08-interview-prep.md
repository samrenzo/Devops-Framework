# Interview Prep / How to Explain This Project

## The 30-second elevator pitch

"I built a self-hosted Internal Developer Platform from scratch — Linux
foundations up through IAM, Terraform, Kubernetes, GitOps CI/CD, secrets
management, observability, alerting, backup/DR, ingress, cost governance,
and a developer portal — under a hard $0 AWS Free Tier budget. Every phase
runs real, working infrastructure, and every place I chose a lighter tool
over the 'standard' heavy one, I documented exactly why and what I'd do
differently with a real budget."

That last sentence is the one that separates this from a checklist project.
Lead with it.

## The single most important talking point

**You made real engineering trade-offs under a real constraint, and you can
defend every one of them.** Not "I ran out of time," but "I chose X over Y
because Z, and here's the cost I accepted." That's the difference between
"I followed a tutorial" and "I made judgment calls."

Have these ready, specifically — they're your strongest material:

| If asked... | Point to |
|---|---|
| "Why not managed Kubernetes (EKS)?" | `04-kubernetes/decision-k3s-vs-eks.md` — EKS control plane costs ~$73/mo regardless of usage, never free-tier eligible |
| "How do you handle secrets?" | Vault + Kubernetes auth (Phase 6) — no static credentials anywhere in the whole platform; name the dev-mode trade-off honestly too |
| "What's your CI/CD flow?" | GitHub Actions with OIDC (no stored AWS keys) → lint/test/SAST/SCA/Trivy/DAST gates → ArgoCD GitOps sync |
| "How do you know if something breaks?" | Prometheus/Grafana/Loki (Phase 7) + Alertmanager routing to Slack (Phase 8), built on custom app metrics you instrumented yourself |
| "What's your DR story?" | Be precise: single-node "rebuild from IaC+GitOps," not multi-AZ failover — and you have a timed drill runbook proving it, not just a claim |
| "What would you do differently with more budget?" | The table in `docs/05-how-to-extend.md` — EKS, Vault HA, service mesh, Kubecost, Chaos Mesh, Backstage — you know exactly what each unlocks |
| "What was the hardest part?" | Probably: RAM budgeting across simultaneous tools on one node (be honest — this is a real, relatable engineering constraint, not a weakness to hide) |

## Anticipated deeper questions and how to answer them

**"Isn't a single node kind of a toy setup?"**
Yes, and say so directly — then pivot to what it *does* prove: every layer
of a production-realistic platform, built and understood, with an explicit
map (see `docs/05-how-to-extend.md`) of exactly what changes at real scale.
A toy that's honest about being a toy, with a clear upgrade path, reads as
more credible than a project that pretends to be production-scale.

**"Why didn't you just use Backstage / Kubecost / Istio — they're industry
standard?"**
Because "industry standard" tools are usually sized for teams and clusters,
not a single free-tier node running one app — installing them here would
either not run at all or run so degraded it wouldn't demonstrate anything
real. Naming the RAM/cost math explicitly (you have the numbers in every
`decision-*.md`) is more convincing than installing them for the résumé
line.

**"How would this actually scale to a real team?"**
Multiple angles ready: EKS instead of k3s (IRSA replaces several manual
patterns), Vault HA, real per-service Kubecost attribution once there's
more than one service/team sharing a cluster, a service mesh once services
actually talk to each other, Backstage once there's a real multi-team
catalog to maintain. You're not guessing here — every one of these is
already written down as "the next step" in the relevant decision doc.

**"Walk me through what happens when you push a commit."**
This is the deploy-flow diagram/doc
(`docs/03-architecture-reference.md`) verbatim — practice saying it out
loud without reading: push → GitHub Actions (lint/test/SAST/SCA/build/
Trivy scan) → OIDC-authenticated push to ECR with immutable SHA tags →
auto-commit bumps the Helm values → ArgoCD notices and syncs → k3s pulls
the image via a refreshed pull secret → Ingress routes traffic to it.

**"What security practices did you actually implement, concretely?"**
List them plainly, they're real: least-privilege IAM (Phase 1), OIDC
federation instead of static CI credentials (Phase 5), non-root containers
enforced by policy not just convention (Kyverno, Phase 6), SAST+SCA+DAST as
CI gates not just container scanning (Phase 6), Vault-backed secrets with
Kubernetes-auth scoping (Phase 6), locked-down Security Groups by default
everywhere (never `0.0.0.0/0` except the one deliberate, documented,
variable-gated exception in Phase 10).

## Numbers worth having memorized (from your own runs)

These come from *your* actual execution, not this doc — fill them in after
you run the relevant phase, and keep them current:

- Pod-kill recovery time (`09-reliability/chaos/pod-kill-experiment.sh` output)
- Full DR drill duration, start to `/healthz` responding again
  (`09-reliability/dr-drill.md`)
- Image size after the multi-stage Docker build (Phase 3)
- Roughly how many things can run simultaneously on the 1GB node before
  OOM pressure (your own testing, referenced throughout Phase 6+ docs)

Real numbers from your own runs beat any generic claim — "my DR drill takes
about 14 minutes end to end" is a sentence an interviewer remembers.

## What NOT to do when explaining this

- Don't claim capabilities the architecture doesn't have (zero-downtime
  failover, multi-region — it's one node, say so).
- Don't apologize for the free-tier constraint — frame it as the thing that
  forced real trade-off decisions, which is more interesting than infinite
  budget would have been.
- Don't recite tool names without being able to say *why* each one is there
  — if you can't explain a phase's decision doc in your own words, re-read
  it before the conversation, don't skip past it.
