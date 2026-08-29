#!/usr/bin/env bash
#
# refresh-ecr-secret.sh — creates/refreshes a Kubernetes docker-registry Secret
# for pulling from ECR. ECR auth tokens expire every 12 hours, and k3s (unlike
# EKS) has no IRSA to handle this automatically - so this needs to be re-run
# periodically. In Phase 5 we'll wire this into a CronJob running inside the
# cluster itself, so it stops being a manual step.
#
# Usage: ./refresh-ecr-secret.sh [namespace]
#
set -euo pipefail

NAMESPACE="${1:-dev}"
: "${AWS_PROFILE:=devops-platform}"
REGION="${AWS_REGION:-ap-south-1}"
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

kubectl create secret docker-registry ecr-pull-secret \
  --docker-server="${ACCOUNT_ID}.dkr.ecr.${REGION}.amazonaws.com" \
  --docker-username=AWS \
  --docker-password="$(aws ecr get-login-password --region "$REGION")" \
  --namespace="$NAMESPACE" \
  --dry-run=client -o yaml | kubectl apply -f -

echo "ECR pull secret refreshed in namespace '$NAMESPACE'. Valid for 12 hours."
echo "Reference it in a pod spec via: imagePullSecrets: [{name: ecr-pull-secret}]"
