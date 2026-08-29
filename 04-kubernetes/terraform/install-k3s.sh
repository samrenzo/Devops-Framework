#!/usr/bin/env bash
# Runs once on first boot via EC2 user-data. Installs k3s in a single-node
# config (server = control plane + worker combined, appropriate for a
# free-tier single-node cluster).
set -euo pipefail

# --write-kubeconfig-mode 644 so we can scp the kubeconfig off without sudo gymnastics.
# --disable traefik: we'll manage ingress deliberately in Phase 10, not accept the default.
curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC="--write-kubeconfig-mode 644 --disable traefik" sh -

# Wait for node Ready before finishing user-data (helps automated verification later)
for i in $(seq 1 30); do
  if /usr/local/bin/kubectl get nodes 2>/dev/null | grep -q " Ready"; then
    break
  fi
  sleep 5
done
