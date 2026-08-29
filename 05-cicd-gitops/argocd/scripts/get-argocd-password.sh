#!/usr/bin/env bash
#
# get-argocd-password.sh — retrieves the initial admin password ArgoCD
# auto-generates on install. Change it after first login (argocd account
# update-password), this is a bootstrap credential only.
#
set -euo pipefail

kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d
echo ""
echo "Username: admin"
echo "Log in, then change this password immediately."
