#!/usr/bin/env bash
#
# teardown.sh — uninstalls Velero from the cluster and destroys the S3
# bucket + IAM policy via terraform. Note: this deletes backup DATA in S3
# too (the bucket itself) - if you just want to stop paying attention to
# Velero without losing backups, uninstall only (skip the terraform destroy).
#
set -euo pipefail
: "${KUBECONFIG:?Set KUBECONFIG first}"

read -p "Uninstall Velero from the cluster? (y/N) " confirm
if [[ "$confirm" == "y" || "$confirm" == "Y" ]]; then
  kubectl delete namespace velero --ignore-not-found
  echo "Velero uninstalled."
fi

read -p "ALSO destroy the S3 backup bucket and all backup data? (y/N) " confirm2
if [[ "$confirm2" == "y" || "$confirm2" == "Y" ]]; then
  cd "$(dirname "$0")/../terraform"
  terraform destroy -auto-approve
  echo "Backup bucket and IAM policy destroyed."
else
  echo "Bucket preserved."
fi
