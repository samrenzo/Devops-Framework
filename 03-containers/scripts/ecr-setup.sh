#!/usr/bin/env bash
#
# ecr-setup.sh — creates a private ECR repository with:
#   - scanOnPush enabled (ECR's own basic scanning, in addition to Trivy locally)
#   - a lifecycle policy that expires old untagged images, so free-tier storage
#     (500MB/mo private) doesn't quietly fill up with build cruft
#
set -euo pipefail

: "${AWS_PROFILE:=devops-platform}"
REPO_NAME="${REPO_NAME:-devops-platform/sample-app}"
REGION="${AWS_REGION:-ap-south-1}"

echo "== Creating ECR repo: $REPO_NAME in $REGION =="

aws ecr describe-repositories --repository-names "$REPO_NAME" --region "$REGION" >/dev/null 2>&1 \
  && echo "Repo already exists, skipping creation." \
  || aws ecr create-repository \
       --repository-name "$REPO_NAME" \
       --region "$REGION" \
       --image-scanning-configuration scanOnPush=true \
       --image-tag-mutability IMMUTABLE

# Lifecycle policy: keep last 5 tagged images, expire untagged images after 3 days.
cat > /tmp/lifecycle-policy.json <<'EOF'
{
  "rules": [
    {
      "rulePriority": 1,
      "description": "Expire untagged images after 3 days",
      "selection": { "tagStatus": "untagged", "countType": "sinceImagePushed", "countUnit": "days", "countNumber": 3 },
      "action": { "type": "expire" }
    },
    {
      "rulePriority": 2,
      "description": "Keep only last 10 tagged images (covers both v* manual tags and git-sha CI tags)",
      "selection": { "tagStatus": "tagged", "countType": "imageCountMoreThan", "countNumber": 10 },
      "action": { "type": "expire" }
    }
  ]
}
EOF

aws ecr put-lifecycle-policy \
  --repository-name "$REPO_NAME" \
  --region "$REGION" \
  --lifecycle-policy-text "file:///tmp/lifecycle-policy.json"

rm -f /tmp/lifecycle-policy.json

REPO_URI=$(aws ecr describe-repositories --repository-names "$REPO_NAME" --region "$REGION" \
  --query "repositories[0].repositoryUri" --output text)

echo "Repo ready: $REPO_URI"
echo "IMMUTABLE tags: you must use a new tag per push (e.g. v1, v2 - not 'latest')."
