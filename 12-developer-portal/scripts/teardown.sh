#!/usr/bin/env bash
set -euo pipefail
: "${KUBECONFIG:?Set KUBECONFIG first}"

kubectl delete -f "$(dirname "$0")/../k8s/deployment.yaml" --ignore-not-found
kubectl delete ingress portal -n dev --ignore-not-found
kubectl delete configmap portal-html -n dev --ignore-not-found
echo "Portal removed."
