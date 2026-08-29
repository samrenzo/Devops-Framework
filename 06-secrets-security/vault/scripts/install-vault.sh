#!/usr/bin/env bash
#
# install-vault.sh — installs Vault (dev mode) into the k3s cluster via Helm.
# Prereq: KUBECONFIG set (Phase 4), helm installed locally.
#
set -euo pipefail
: "${KUBECONFIG:?Set KUBECONFIG first - see Phase 4}"

echo "== Adding HashiCorp Helm repo =="
helm repo add hashicorp https://helm.releases.hashicorp.com 2>/dev/null || true
helm repo update

echo "== Creating vault namespace =="
kubectl create namespace vault --dry-run=client -o yaml | kubectl apply -f -

echo "== Installing Vault (dev mode, trimmed resources) =="
helm upgrade --install vault hashicorp/vault \
  --namespace vault \
  -f "$(dirname "$0")/../values.yaml" \
  --wait --timeout 180s

echo ""
echo "== Vault installed. Dev root token: root-token-for-learning-only =="
echo "Verify: kubectl -n vault get pods   (should show vault-0 Running)"
echo "Next: ./configure-vault.sh"
