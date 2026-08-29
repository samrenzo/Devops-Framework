#!/usr/bin/env bash
#
# teardown.sh — uninstalls Vault. Safe/expected to do this between sessions
# since dev mode is in-memory anyway (nothing persists across a restart even
# if you leave it running).
#
set -euo pipefail
: "${KUBECONFIG:?Set KUBECONFIG first}"

read -p "Uninstall Vault from the cluster? (y/N) " confirm
if [[ "$confirm" == "y" || "$confirm" == "Y" ]]; then
  helm uninstall vault -n vault
  kubectl delete namespace vault
  echo "Vault uninstalled."
else
  echo "Skipped."
fi
