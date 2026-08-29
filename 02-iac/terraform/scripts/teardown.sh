#!/usr/bin/env bash
#
# teardown.sh — destroys the dev VPC environment. Does NOT touch the bootstrap
# state bucket/DynamoDB table (those are meant to persist across the whole project).
#
set -euo pipefail

cd "$(dirname "$0")/../environments/dev"

echo "This will run 'terraform destroy' on the dev VPC environment."
echo "Resources affected: VPC, subnets, route tables, IGW, security groups,"
echo "and the NAT instance (if enable_nat_instance=true)."
read -p "Continue? (y/N) " confirm
if [[ "$confirm" != "y" && "$confirm" != "Y" ]]; then
  echo "Aborted."
  exit 0
fi

terraform destroy -auto-approve

echo ""
echo "Destroy complete. Running free-tier guard to confirm nothing's left running..."
../../../../00-foundations/scripts/free-tier-guard.sh || true
