#!/usr/bin/env bash
#
# install-loki.sh — installs Loki + Promtail (single-binary, filesystem
# storage), then adds Loki as a second Grafana datasource so logs and
# metrics are queryable from the same UI.
#
set -euo pipefail
: "${KUBECONFIG:?Set KUBECONFIG first}"

echo "== Adding grafana Helm repo (same repo as the Grafana chart) =="
helm repo add grafana https://grafana.github.io/helm-charts 2>/dev/null || true
helm repo update

echo "== Installing Loki + Promtail =="
helm upgrade --install loki grafana/loki-stack \
  --namespace observability \
  -f "$(dirname "$0")/../values.yaml" \
  --wait --timeout 180s

echo "== Adding Loki as a Grafana datasource =="
kubectl -n observability patch configmap grafana \
  --type merge -p '{}' 2>/dev/null || true
# Simpler and more reliable than patching Grafana's Helm-managed ConfigMap
# directly: add the datasource via Grafana's HTTP API, which works
# regardless of how the ConfigMap was templated.
kubectl -n observability run add-loki-datasource --rm -i --restart=Never \
  --image=curlimages/curl:8.7.1 -- \
  curl -s -X POST http://admin:admin-change-me@grafana.observability.svc.cluster.local/api/datasources \
    -H "Content-Type: application/json" \
    -d '{"name":"Loki","type":"loki","url":"http://loki.observability.svc.cluster.local:3100","access":"proxy"}'

echo ""
echo "== Loki installed. In Grafana, use Explore with the Loki datasource. =="
echo "Try query: {namespace=\"dev\"}"
