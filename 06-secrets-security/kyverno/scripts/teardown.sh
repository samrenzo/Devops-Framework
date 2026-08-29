#!/usr/bin/env bash
#
# teardown.sh — uninstalls Kyverno and its policies. Useful to free RAM for
# a Vault-focused demo session, or vice versa (see install-kyverno.sh caveat).
#
set -euo pipefail
: "${KUBECONFIG:?Set KUBECONFIG first}"

read -p "Uninstall Kyverno and its policies? (y/N) " confirm
if [[ "$confirm" == "y" || "$confirm" == "Y" ]]; then
  kubectl delete -f "$(dirname "$0")/../policies/require-non-root.yaml" --ignore-not-found
  kubectl delete -f "$(dirname "$0")/../policies/require-resource-limits.yaml" --ignore-not-found
  kubectl delete -f https://github.com/kyverno/kyverno/releases/latest/download/install.yaml --ignore-not-found
  kubectl delete namespace kyverno --ignore-not-found
  echo "Kyverno uninstalled."
else
  echo "Skipped."
fi
