#!/usr/bin/env bash
#
# deploy-portal.sh — substitutes NODE_IP and REPO_URL into index.html,
# generates the ConfigMap from the result, and applies everything.
#
# Usage: ./deploy-portal.sh <node_public_ip> <github_repo_url>
# Example: ./deploy-portal.sh 3.110.45.201 https://github.com/yourname/devops-platform
#
set -euo pipefail
: "${KUBECONFIG:?Set KUBECONFIG first}"

NODE_IP="${1:?Usage: ./deploy-portal.sh <node_public_ip> <github_repo_url>}"
REPO_URL="${2:?Usage: ./deploy-portal.sh <node_public_ip> <github_repo_url>}"
SCRIPT_DIR="$(dirname "$0")"

echo "== Rendering portal HTML with NODE_IP=$NODE_IP, REPO_URL=$REPO_URL =="
RENDERED=$(mktemp)
sed -e "s#NODE_IP#${NODE_IP}#g" -e "s#REPO_URL#${REPO_URL}#g" \
  "$SCRIPT_DIR/../portal/index.html" > "$RENDERED"

echo "== Generating ConfigMap from rendered HTML =="
kubectl create configmap portal-html \
  --from-file=index.html="$RENDERED" \
  --namespace dev \
  --dry-run=client -o yaml | kubectl apply -f -
rm -f "$RENDERED"

echo "== Applying deployment/service =="
kubectl apply -f "$SCRIPT_DIR/../k8s/deployment.yaml"

echo "== Applying Ingress =="
sed "s/NODE_PUBLIC_IP/${NODE_IP}/g" "$SCRIPT_DIR/../k8s/ingress.yaml" | kubectl apply -f -

echo ""
echo "== Portal deployed. Open: =="
echo "https://portal.${NODE_IP}.nip.io"
echo "(self-signed cert - browser warning expected, same as the sample app)"
