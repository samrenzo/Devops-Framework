# Phase 6 — Secrets & Security (DevSecOps)

## What's here

- `vault/` — Vault (dev mode) + Kubernetes auth, so pods authenticate via
  their ServiceAccount identity instead of any static credential. See
  `vault/design-decisions.md` for the Agent Injector vs initContainer
  trade-off and the current integration boundary.
- `kyverno/` — policy-as-code: two ClusterPolicies (non-root required,
  resource limits required) plus a deliberately-broken test pod to prove
  enforcement actually blocks things, not just logs them.
- Pipeline additions (in `05-cicd-gitops/github-actions/ci.yml`, not
  duplicated here): SAST (Bandit), SCA (pip-audit), and DAST (OWASP ZAP
  baseline against an ephemeral container in the runner).

## RAM reality check for the free-tier t3.micro

Running k3s + ArgoCD + Vault + Kyverno + the app **simultaneously** on 1GB of
RAM is genuinely tight. Recommended approach for demos/interviews:

1. Keep k3s + ArgoCD + the app running as the baseline (Phases 4-5).
2. Install Vault, demonstrate the secret-fetch flow, then either leave it (if
   there's headroom) or `vault/scripts/teardown.sh` it.
3. Install Kyverno separately, demonstrate the rejected test pod, then either
   leave it or `kyverno/scripts/teardown.sh` it.
4. If demoing live to someone, running Vault OR Kyverno alongside the base
   stack is safe; running both at once may cause OOM pressure - test this
   yourself and note the actual behavior you observe, since it depends on
   exactly what else is scheduled at the time.

This constraint is worth stating directly in a portfolio walkthrough — it
demonstrates you understand resource planning, not just tool installation.

## Order of operations

```
./vault/scripts/install-vault.sh
./vault/scripts/configure-vault.sh
# set vault.enabled: true in 04-kubernetes/helm/sample-app/values.yaml, helm upgrade
./kyverno/scripts/install-kyverno.sh
kubectl apply -f kyverno/policies/require-non-root.yaml
kubectl apply -f kyverno/policies/require-resource-limits.yaml
kubectl apply -f kyverno/policies/test-bad-pod.yaml   # should be REJECTED
```
