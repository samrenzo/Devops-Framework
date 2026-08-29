#!/usr/bin/env bash
#
# install-kyverno.sh — installs Kyverno (policy-as-code admission controller)
# via its official manifest.
#
# HONEST RAM CAVEAT: Kyverno's admission webhook + background controller adds
# roughly 100-150Mi of steady-state memory on top of everything else already
# running (k3s system pods, ArgoCD, Vault, the app). On a 1GB t3.micro this
# may be tight alongside Vault. If pods start getting OOMKilled after
# installing this, that's the free-tier ceiling talking, not a bug - the
# realistic move is to demo Kyverno and Vault in separate sessions rather
# than running everything simultaneously, or size up the node temporarily
# (still free tier: t3.micro -> t3.small briefly is NOT free tier, so instead
# just uninstall one before installing the other for a live demo).
#
set -euo pipefail
: "${KUBECONFIG:?Set KUBECONFIG first}"

echo "== Installing Kyverno =="
kubectl create namespace kyverno --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -f https://github.com/kyverno/kyverno/releases/latest/download/install.yaml

echo "== Waiting for Kyverno to be ready (can take a couple minutes) =="
kubectl -n kyverno wait --for=condition=Available --timeout=180s deployment/kyverno-admission-controller || \
  echo "Still starting - check: kubectl -n kyverno get pods"

echo ""
echo "Next: kubectl apply -f ../policies/"
