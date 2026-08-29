#!/usr/bin/env bash
#
# install-alerting.sh — upgrades the existing Prometheus release (from Phase
# 7) to enable Alertmanager and load the alert rules. Requires secrets.yaml
# to exist (copy secrets.yaml.example and fill in Slack or email details).
#
set -euo pipefail
: "${KUBECONFIG:?Set KUBECONFIG first}"

SCRIPT_DIR="$(dirname "$0")"
SECRETS_FILE="$SCRIPT_DIR/../secrets.yaml"

if [[ ! -f "$SECRETS_FILE" ]]; then
  echo "ERROR: $SECRETS_FILE not found."
  echo "Copy secrets.yaml.example to secrets.yaml and fill in Slack webhook or SMTP details first."
  exit 1
fi

echo "== Upgrading Prometheus release: enabling Alertmanager + rules =="
helm upgrade prometheus prometheus-community/prometheus \
  --namespace observability \
  -f "$SCRIPT_DIR/../../07-observability/prometheus/values.yaml" \
  -f "$SCRIPT_DIR/../alerting-rules.yaml" \
  -f "$SCRIPT_DIR/../alertmanager.yaml" \
  -f "$SECRETS_FILE" \
  --wait --timeout 180s

echo ""
echo "== Alerting enabled. Verify rules loaded: =="
echo "kubectl -n observability port-forward svc/prometheus-server 9090:80"
echo "Open http://localhost:9090/alerts - should list SampleAppHighErrorRate etc. as 'inactive'"
echo ""
echo "Verify Alertmanager itself (service name may vary by chart version -"
echo "run 'kubectl -n observability get svc' if this doesn't match):"
echo "kubectl -n observability port-forward svc/prometheus-alertmanager 9093:80"
echo "Open http://localhost:9093"
