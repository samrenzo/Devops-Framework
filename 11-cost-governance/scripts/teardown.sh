#!/usr/bin/env bash
#
# teardown.sh — destroys the CloudTrail trail, its S3 bucket, and the
# per-service budgets. Does NOT touch Phase 1's original budget alarm or the
# IAM policy (permissions are cheap to leave; removing them would break
# earlier phases' scripts).
#
set -euo pipefail

cd "$(dirname "$0")/../terraform"

echo "This will destroy: the CloudTrail trail, its S3 log bucket (and all"
echo "logged events in it), and the per-service EC2/S3 budgets."
read -p "Continue? (y/N) " confirm
if [[ "$confirm" != "y" && "$confirm" != "Y" ]]; then
  echo "Aborted."
  exit 0
fi

terraform destroy -auto-approve

echo ""
echo "Destroy complete. Phase 1's original \$1 budget alarm is untouched -"
echo "tear that down separately via 01-cloud-iam/scripts/teardown.sh if desired."
