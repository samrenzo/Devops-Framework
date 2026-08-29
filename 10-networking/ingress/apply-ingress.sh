#!/usr/bin/env bash
#
# apply-ingress.sh — substitutes the real node IP into the nip.io hostname
# and applies the Ingress. Usage: ./apply-ingress.sh <node_public_ip>
#
set -euo pipefail
: "${KUBECONFIG:?Set KUBECONFIG first}"

NODE_IP="${1:?Usage: ./apply-ingress.sh <node_public_ip>}"

sed "s/NODE_PUBLIC_IP/${NODE_IP}/g" "$(dirname "$0")/sample-app-ingress.yaml" | kubectl apply -f -

echo ""
echo "Applied. Try:"
echo "  curl -k https://sample-app.${NODE_IP}.nip.io/healthz"
echo "(-k needed: the self-signed CA isn't in your local trust store - that's"
echo " expected, see decision-mesh-and-tls.md for the real-cert alternative)"
