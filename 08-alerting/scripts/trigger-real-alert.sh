#!/usr/bin/env bash
#
# trigger-real-alert.sh — hits /crash repeatedly to push app_error_count's
# rate above the SampleAppHighErrorRate threshold for real, so you can watch
# the full chain: app error -> metric -> Prometheus rule fires -> Alertmanager
# -> Slack/email, with a 2-minute "for:" delay exactly as configured.
#
# Usage: ./trigger-real-alert.sh <node_public_ip>
#
set -euo pipefail

NODE_IP="${1:?Usage: ./trigger-real-alert.sh <node_public_ip>}"

echo "Hammering /crash for ~3 minutes to sustain the alert's 'for: 2m' window..."
END=$((SECONDS + 180))
while [ $SECONDS -lt $END ]; do
  curl -s "http://${NODE_IP}:30080/crash" > /dev/null || true
  sleep 2
done

echo "Done. Check Prometheus (http://localhost:9090/alerts) - SampleAppHighErrorRate"
echo "should have moved from 'inactive' to 'pending' to 'firing'."
