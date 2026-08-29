#!/usr/bin/env bash
#
# push.sh — tags and pushes the built image to your private ECR repo.
# Run build.sh and scan.sh first - this script does NOT re-scan for you.
#
# Usage: ./push.sh v1
#
set -euo pipefail

TAG="${1:?Usage: ./push.sh <version-tag>}"
: "${AWS_PROFILE:=devops-platform}"
REPO_NAME="${REPO_NAME:-devops-platform/sample-app}"
REGION="${AWS_REGION:-ap-south-1}"
LOCAL_IMAGE="devops-platform/sample-app:$TAG"

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
ECR_URI="${ACCOUNT_ID}.dkr.ecr.${REGION}.amazonaws.com/${REPO_NAME}"

echo "== Authenticating to ECR =="
aws ecr get-login-password --region "$REGION" | docker login --username AWS --password-stdin "${ACCOUNT_ID}.dkr.ecr.${REGION}.amazonaws.com"

echo "== Tagging and pushing $LOCAL_IMAGE -> $ECR_URI:$TAG =="
docker tag "$LOCAL_IMAGE" "$ECR_URI:$TAG"
docker push "$ECR_URI:$TAG"

echo ""
echo "Pushed: $ECR_URI:$TAG"
