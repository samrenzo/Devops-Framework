#!/usr/bin/env bash
#
# teardown.sh — removes ArgoCD from the cluster and destroys the GitHub OIDC
# IAM role. Does not touch the k3s node itself (that's Phase 4's teardown).
#
set -euo pipefail

echo "This will:"
echo "  1. Uninstall ArgoCD from the cluster (kubectl delete namespace argocd)"
echo "  2. Destroy the GitHub OIDC IAM role via terraform"
read -p "Continue? (y/N) " confirm
if [[ "$confirm" != "y" && "$confirm" != "Y" ]]; then
  echo "Aborted."
  exit 0
fi

echo "== Removing ArgoCD =="
kubectl delete namespace argocd --ignore-not-found=true

echo "== Destroying GitHub OIDC role =="
cd "$(dirname "$0")/../terraform-oidc"
terraform destroy -auto-approve

echo "Done. Note: the ecr-secret-refresh CronJob in the 'dev' namespace is"
echo "unaffected - remove it separately with:"
echo "  kubectl delete -f ../argocd/ecr-secret-refresh-cronjob.yaml"
