#!/usr/bin/env bash
#
# teardown.sh — destroys the k3s node via terraform. Namespaces/deployments
# inside the cluster disappear along with the instance, nothing else to clean.
#
set -euo pipefail

cd "$(dirname "$0")/../terraform"

echo "This will destroy the k3s EC2 node (t3.micro) and its associated"
echo "security group, IAM role, and key pair. All workloads on it are lost."
read -p "Continue? (y/N) " confirm
if [[ "$confirm" != "y" && "$confirm" != "Y" ]]; then
  echo "Aborted."
  exit 0
fi

terraform destroy -auto-approve

echo ""
echo "Destroy complete. Running free-tier guard..."
../../00-foundations/scripts/free-tier-guard.sh || true
