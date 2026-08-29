#!/usr/bin/env bash
#
# update-iam-policy.sh — pushes a new version of devops-platform-policy
# (managed policies need a new version, not an in-place edit; only 5
# versions are retained, oldest is pruned automatically here).
#
set -euo pipefail

POLICY_NAME="devops-platform-policy"
POLICY_FILE="$(dirname "$0")/../../01-cloud-iam/devops-platform-policy.json"

POLICY_ARN=$(aws iam list-policies --scope Local --query "Policies[?PolicyName=='$POLICY_NAME'].Arn" --output text)
if [[ -z "$POLICY_ARN" ]]; then
  echo "ERROR: policy $POLICY_NAME not found. Run Phase 1's iam-bootstrap.sh first."
  exit 1
fi

# Prune oldest non-default version if already at the 5-version limit
VERSIONS=$(aws iam list-policy-versions --policy-arn "$POLICY_ARN" --query "Versions[?IsDefaultVersion==\`false\`].VersionId" --output text)
COUNT=$(echo "$VERSIONS" | wc -w)
if [[ "$COUNT" -ge 4 ]]; then
  OLDEST=$(echo "$VERSIONS" | tr '\t' '\n' | sort | head -1)
  echo "Pruning oldest policy version $OLDEST to stay under the 5-version limit..."
  aws iam delete-policy-version --policy-arn "$POLICY_ARN" --version-id "$OLDEST"
fi

aws iam create-policy-version \
  --policy-arn "$POLICY_ARN" \
  --policy-document "file://$POLICY_FILE" \
  --set-as-default

echo "Policy updated with CloudTrail permissions (Phase 11). New version set as default."
