#!/usr/bin/env bash
#
# install-ingress-nginx.sh — installs the NGINX Ingress Controller, trimmed
# and using hostNetwork (see values.yaml comments).
#
set -euo pipefail
: "${KUBECONFIG:?Set KUBECONFIG first}"

echo "== Adding ingress-nginx Helm repo =="
helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx 2>/dev/null || true
helm repo update

echo "== Creating ingress-nginx namespace =="
kubectl create namespace ingress-nginx --dry-run=client -o yaml | kubectl apply -f -

echo "== Installing ingress-nginx =="
helm upgrade --install ingress-nginx ingress-nginx/ingress-nginx \
  --namespace ingress-nginx \
  -f "$(dirname "$0")/../values.yaml" \
  --wait --timeout 180s

echo ""
echo "== Installed. Confirm it's bound to the node's ports 80/443: =="
echo "kubectl -n ingress-nginx get pods -o wide"
echo "curl -I http://<node_public_ip>/   (expect a 404 from nginx - no Ingress rules yet)"
