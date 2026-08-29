#!/usr/bin/env bash
#
# teardown.sh — uninstalls Prometheus, Grafana, and Loki. Run individually
# instead if you only want to free up RAM for one of them - see README.md.
#
set -euo pipefail
: "${KUBECONFIG:?Set KUBECONFIG first}"

read -p "Uninstall the full observability stack (Prometheus+Grafana+Loki)? (y/N) " confirm
if [[ "$confirm" != "y" && "$confirm" != "Y" ]]; then
  echo "Skipped."
  exit 0
fi

helm uninstall loki -n observability 2>/dev/null || true
helm uninstall grafana -n observability 2>/dev/null || true
helm uninstall prometheus -n observability 2>/dev/null || true
kubectl delete namespace observability --ignore-not-found

echo "Observability stack uninstalled."
