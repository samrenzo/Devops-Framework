# Purpose & Philosophy

## What this project actually is

An **Internal Developer Platform (IDP)**, built from scratch and by hand,
one layer at a time. Not a tutorial you followed once — a working system you
built, understand end to end, and can operate, break, fix, and extend.

The two goals stated at the start of this project were:

1. **Portfolio piece** — something demoable to employers that shows real
   depth, not just tool familiarity.
2. **Foundation for real production use** — built with production patterns
   (least privilege, GitOps, policy-as-code, observability, DR) even though
   it currently runs one small app on one free-tier node.

Both goals shaped the same decision, over and over: **build it the way
you'd actually explain defending it in a design review**, not the way that
looks most impressive in a screenshot.

## The problem this solves (the real-world version)

Modern DevOps pain isn't "we don't have tools" — most teams have 15+ of
them (Jenkins, Terraform, Kubernetes, Prometheus, Vault...), each with its
own config, auth, and UI. The actual pain is:

- **No single source of truth** — infra state, pipeline status, security
  posture, and cost live in different dashboards nobody checks together.
- **Manual glue work** — someone hand-wires Slack alerts, hand-writes
  runbooks, hand-checks compliance, and that knowledge lives in their head.
- **Security bolted on late** — scanning happens after deploy, not before
  merge.
- **Onboarding pain** — a new engineer takes weeks to understand "how we
  deploy things here" because nothing is written down or automated.

This project is one coherent answer to all of that, assembled layer by
layer so every piece is understood, not just installed.

## The constraint that shaped everything: $0 budget

Every phase in this build operates under a hard AWS Free Tier constraint.
This wasn't a limitation to work around quietly — it's the single biggest
influence on the architecture, and naming it honestly is itself part of the
portfolio value.

Free tier forced real engineering trade-offs instead of "just use the
biggest/best tool":

- k3s instead of EKS (Phase 4) — EKS's control plane alone costs ~$73/mo.
- No Kubecost (Phase 11), no service mesh (Phase 10), no Chaos Mesh (Phase
  9) — each would want more RAM than the entire node has.
- Vault in dev mode (Phase 6) — a real HA Vault needs more nodes than exist.
- Resource-only Velero backups (Phase 9), not full PV snapshots.

None of these are corners cut silently. Every one has a
`decision-*.md` file in its phase explaining exactly what was traded away
and why, and what you'd do differently with a real budget. **That pattern —
name the trade-off, don't hide it — is the throughline of the entire
project**, and it's worth carrying into how you talk about this platform to
anyone else.

## Why "honest trade-offs" beats "everything installed"

A repo with Kubecost, Istio, Chaos Mesh, and a full Backstage instance all
installed on a single t3.micro would either not run at all, or run so
degraded that none of it demonstrates anything real. A repo that says "here
is exactly what I chose not to install, and here is precisely why, and here
is what I'd add first with more budget" demonstrates actual engineering
judgment — the thing a portfolio is supposed to prove in the first place.

## Who this documentation set is for

You, later — after enough time has passed that the details aren't fresh.
These docs assume you built the thing (so they don't re-explain basic
Kubernetes/Terraform concepts) but they don't assume you remember exactly
why a given script does what it does six months from now.
