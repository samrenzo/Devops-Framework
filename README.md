# DevOps Platform — Built From Scratch, Phase by Phase

A self-built Internal Developer Platform (IDP), assembled incrementally to deeply
understand every layer of the modern DevOps stack — from Linux fundamentals to a
unified developer portal.

**Goals:** portfolio piece + reusable foundation for real projects.
**Constraint:** AWS Free Tier only — every phase includes a teardown script.

## Start here

**New to this repo? Read [`docs/`](docs/README.md) first.** It's the
cross-cutting reference: purpose & philosophy, getting started, architecture,
a per-phase quick-reference cheat sheet, how to extend or simplify the
platform, troubleshooting by phase, interview/explain-it prep, and a
glossary. Each phase folder below also has its own `README.md` and usually a
`decision-*.md` explaining the trade-off made in that phase specifically.

## Structure

| Folder | Phase |
|---|---|
| `00-foundations/` | Linux, bash, Git workflow |
| `01-cloud-iam/` | AWS account structure, IAM, networking |
| `02-iac/` | Terraform + Ansible |
| `03-containers/` | Docker, image scanning |
| `04-kubernetes/` | Cluster, Helm, namespaces |
| `05-cicd-gitops/` | Pipelines + ArgoCD/Flux |
| `06-secrets-security/` | Vault, SAST/SCA/DAST, policy-as-code |
| `07-observability/` | Metrics, logs, traces |
| `08-alerting/` | Alertmanager, Slack/PagerDuty |
| `09-reliability/` | Backup, DR, chaos |
| `10-networking/` | Ingress, service mesh |
| `11-cost-governance/` | Cost dashboards, audit trails |
| `12-developer-portal/` | Single pane of glass |

## Branching model

- `main` — always demoable.
- `phase/NN-name` — one branch per phase, merged via PR once its checklist passes.
- Commits use conventional prefixes: `feat:`, `fix:`, `infra:`, `docs:`, `chore:`.

## Cost discipline

Every AWS-touching phase ships with a `teardown.sh`. Run
`00-foundations/scripts/free-tier-guard.sh` at the end of every session to catch
anything left running.

## Phase status

- [x] Phase 0 — Foundations
- [x] Phase 1 — Cloud & IAM
- [x] Phase 2 — IaC
- [x] Phase 3 — Containers
- [x] Phase 4 — Kubernetes
- [x] Phase 5 — CI/CD & GitOps
- [x] Phase 6 — Secrets & Security
- [x] Phase 7 — Observability
- [x] Phase 8 — Alerting
- [x] Phase 9 — Reliability
- [x] Phase 10 — Networking, Ingress & Service Mesh
- [x] Phase 11 — Cost & Governance
- [x] Phase 12 — Developer Portal

**All 13 phases (0-12) complete.**
