#!/usr/bin/env bash
#
# install-argocd.sh — installs ArgoCD into the k3s cluster (needs KUBECONFIG
# already exported, from Phase 4's get-kubeconfig.sh).
#
set -euo pipefail

echo "== Creating argocd namespace and installing ArgoCD =="
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

echo "== Waiting for argocd-server to be ready (can take a couple minutes on a t3.micro) =="
kubectl -n argocd rollout status deployment/argocd-server --timeout=300s

# ---- Resource trim for a 1GB t3.micro ----
# Full ArgoCD ships with Dex (SSO) and a notifications controller we don't
# need for this project. On a 1GB node running k3s + ArgoCD + the sample app,
# every unused component matters. Scaling these to zero rather than deleting
# them keeps the option open to re-enable later without reinstalling.
echo "== Trimming unused components (Dex SSO, notifications) to fit free-tier RAM =="
kubectl -n argocd scale deployment argocd-dex-server --replicas=0 || true
kubectl -n argocd scale deployment argocd-notifications-controller --replicas=0 || true

echo "== Exposing ArgoCD UI via NodePort (30443) for demo access =="
kubectl -n argocd patch svc argocd-server -p '{"spec": {"type": "NodePort", "ports": [{"port": 443, "targetPort": 8080, "nodePort": 30443}]}}'

echo ""
echo "ArgoCD installed. Get the initial admin password with:"
echo "  ./get-argocd-password.sh"
echo "Access UI at: https://<node_public_ip>:30443 (self-signed cert - browser will warn, that's expected)"
echo ""
echo "NOTE: if the node feels memory-starved (check with 'kubectl top nodes' or"
echo "'free -h' via SSH), consider using 'kubectl argo cd' CLI-only workflows"
echo "instead of the UI, or bump the node to t3.small (not free tier, ~\$7-8/mo)."
