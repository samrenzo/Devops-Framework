#!/usr/bin/env bash
#
# teardown.sh — removes Phase 1 resources. Note: IAM group/user/policy cost
# nothing to leave in place (you'll keep using devops-platform-user going
# forward), so this only tears down the budget alarm if you want a clean slate.
# Included for completeness / the "always provide a teardown" habit.
#
set -euo pipefail

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

echo "This will delete the 'devops-platform-free-tier-guard' budget."
read -p "Continue? (y/N) " confirm
if [[ "$confirm" == "y" || "$confirm" == "Y" ]]; then
  aws budgets delete-budget \
    --account-id "$ACCOUNT_ID" \
    --budget-name "devops-platform-free-tier-guard" \
    && echo "Budget alarm deleted."
else
  echo "Skipped."
fi

echo ""
echo "NOTE: IAM group/user/policy (devops-platform-group / devops-platform-user)"
echo "are NOT deleted by this script — you need them for every later phase."
echo "To remove them manually later: detach policy -> delete policy -> remove"
echo "user from group -> delete access keys -> delete user -> delete group."
