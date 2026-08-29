#!/usr/bin/env bash
#
# install-grafana.sh — installs Grafana with the Prometheus datasource and
# sample-app dashboard pre-provisioned. Run install-prometheus.sh first.
#
set -euo pipefail
: "${KUBECONFIG:?Set KUBECONFIG first}"

echo "== Adding grafana Helm repo =="
helm repo add grafana https://grafana.github.io/helm-charts 2>/dev/null || true
helm repo update

echo "== Applying dashboard ConfigMap =="
kubectl apply -f "$(dirname "$0")/../sample-app-dashboard-configmap.yaml"

echo "== Installing Grafana =="
helm upgrade --install grafana grafana/grafana \
  --namespace observability \
  -f "$(dirname "$0")/../values.yaml" \
  --wait --timeout 180s

echo ""
echo "== Grafana installed. Access via port-forward: =="
echo "kubectl -n observability port-forward svc/grafana 3000:80"
echo "Then open http://localhost:3000  (admin / admin-change-me - change it)"
echo "The 'Sample App' dashboard should already be there under Dashboards."
