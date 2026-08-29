#!/usr/bin/env bash
#
# install-prometheus.sh — installs the plain prometheus-community/prometheus
# chart (not kube-prometheus-stack) with trimmed resources.
#
set -euo pipefail
: "${KUBECONFIG:?Set KUBECONFIG first}"

echo "== Adding prometheus-community Helm repo =="
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts 2>/dev/null || true
helm repo update

echo "== Creating observability namespace =="
kubectl create namespace observability --dry-run=client -o yaml | kubectl apply -f -

echo "== Installing Prometheus (trimmed, 6h retention, 1Gi storage) =="
helm upgrade --install prometheus prometheus-community/prometheus \
  --namespace observability \
  -f "$(dirname "$0")/../values.yaml" \
  --wait --timeout 180s

echo ""
echo "== Prometheus installed. Access via port-forward: =="
echo "kubectl -n observability port-forward svc/prometheus-server 9090:80"
echo "Then open http://localhost:9090, check Status > Targets for the sample app."
