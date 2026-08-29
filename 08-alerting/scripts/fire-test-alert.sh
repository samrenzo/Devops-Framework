#!/usr/bin/env bash
#
# fire-test-alert.sh — posts a synthetic alert directly to Alertmanager's API,
# bypassing Prometheus entirely. Proves the notification pipeline (routing,
# Slack/email delivery) works, independent of whether a real alert condition
# has actually been met yet.
#
# Prereq: kubectl port-forward svc/prometheus-alertmanager 9093:80 running
# in another terminal first (see install-alerting.sh output).
#
set -euo pipefail

ALERTMANAGER_URL="${ALERTMANAGER_URL:-http://localhost:9093}"

curl -s -XPOST "$ALERTMANAGER_URL/api/v2/alerts" -H "Content-Type: application/json" -d '[
  {
    "labels": {
      "alertname": "TestAlert",
      "severity": "warning",
      "namespace": "dev"
    },
    "annotations": {
      "summary": "This is a synthetic test alert",
      "description": "Fired manually via fire-test-alert.sh to verify the notification pipeline end-to-end. Not a real problem."
    },
    "startsAt": "'"$(date -u +%Y-%m-%dT%H:%M:%S.000Z)"'"
  }
]'

echo ""
echo "Test alert posted. Check your Slack channel / email within a minute or two"
echo "(group_wait: 30s in alertmanager.yaml's routing config)."
