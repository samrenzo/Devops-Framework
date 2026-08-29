#!/usr/bin/env bash
#
# install-cert-manager.sh — installs cert-manager and the self-signed
# ClusterIssuer chain (default). For real Let's Encrypt certs, see
# ../letsencrypt-issuer.yaml.example and the decision doc first.
#
set -euo pipefail
: "${KUBECONFIG:?Set KUBECONFIG first}"

echo "== Adding jetstack Helm repo =="
helm repo add jetstack https://charts.jetstack.io 2>/dev/null || true
helm repo update

echo "== Creating cert-manager namespace =="
kubectl create namespace cert-manager --dry-run=client -o yaml | kubectl apply -f -

echo "== Installing cert-manager (this installs CRDs too - can take a minute) =="
helm upgrade --install cert-manager jetstack/cert-manager \
  --namespace cert-manager \
  -f "$(dirname "$0")/../values.yaml" \
  --wait --timeout 180s

echo "== Applying the self-signed issuer chain =="
kubectl apply -f "$(dirname "$0")/../self-signed-issuer.yaml"

echo ""
echo "== Verify: =="
echo "kubectl get clusterissuer"
echo "kubectl -n cert-manager get certificate devops-platform-ca   # should show READY=True"
