#!/usr/bin/env bash
#
# teardown.sh — deletes the ECR repo (and all images in it) plus local images.
# ECR storage is small/cheap even outside free tier, but this keeps the habit
# consistent across every phase.
#
set -euo pipefail

: "${AWS_PROFILE:=devops-platform}"
REPO_NAME="${REPO_NAME:-devops-platform/sample-app}"
REGION="${AWS_REGION:-ap-south-1}"

echo "This will delete ECR repo '$REPO_NAME' and ALL images in it, plus local"
echo "docker images tagged devops-platform/sample-app:*"
read -p "Continue? (y/N) " confirm
if [[ "$confirm" != "y" && "$confirm" != "Y" ]]; then
  echo "Aborted."
  exit 0
fi

aws ecr delete-repository --repository-name "$REPO_NAME" --region "$REGION" --force \
  && echo "ECR repo deleted." || echo "ECR repo delete failed or already gone."

docker images "devops-platform/sample-app" -q | xargs -r docker rmi -f
echo "Local images removed."
