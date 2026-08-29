#!/usr/bin/env bash
#
# get-kubeconfig.sh — copies kubeconfig off the k3s node and points it at the
# node's public IP instead of 127.0.0.1 (k3s writes it for local use by default).
#
# Usage: ./get-kubeconfig.sh <node-public-ip> [ssh-key-path]
#
set -euo pipefail

NODE_IP="${1:?Usage: ./get-kubeconfig.sh <node-public-ip> [ssh-key-path]}"
SSH_KEY="${2:-~/.ssh/id_ed25519}"
OUT="$(dirname "$0")/../kubeconfig"

echo "== Fetching kubeconfig from $NODE_IP =="
ssh -i "$SSH_KEY" -o StrictHostKeyChecking=accept-new "ubuntu@$NODE_IP" \
  "sudo cat /etc/rancher/k3s/k3s.yaml" > "$OUT"

sed -i.bak "s/127.0.0.1/$NODE_IP/" "$OUT"
rm -f "${OUT}.bak"
chmod 600 "$OUT"

echo "Kubeconfig saved to $OUT"
echo "Use it with: export KUBECONFIG=$OUT"
echo "Test with:   kubectl get nodes"
