#!/usr/bin/env bash
#
# teardown.sh — disables Alertmanager, reverting to Phase 7's plain
# Prometheus/Grafana/Loki state without alerting. Doesn't touch Prometheus/
# Grafana/Loki themselves - use 07-observability/scripts/teardown.sh for that.
#
set -euo pipefail
: "${KUBECONFIG:?Set KUBECONFIG first}"

read -p "Disable Alertmanager (revert to Phase 7 baseline)? (y/N) " confirm
if [[ "$confirm" != "y" && "$confirm" != "Y" ]]; then
  echo "Skipped."
  exit 0
fi

helm upgrade prometheus prometheus-community/prometheus \
  --namespace observability \
  -f "$(dirname "$0")/../../07-observability/prometheus/values.yaml" \
  --set alertmanager.enabled=false \
  --wait --timeout 180s

echo "Alertmanager disabled."
