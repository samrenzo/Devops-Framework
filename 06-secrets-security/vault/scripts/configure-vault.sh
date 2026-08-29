#!/usr/bin/env bash
#
# configure-vault.sh — one-time Vault setup:
#   1. Enable the KV v2 secrets engine
#   2. Write a demo secret for the sample app
#   3. Enable Kubernetes auth so pods authenticate via their ServiceAccount
#      token instead of any static credential
#   4. Bind a least-privilege policy to the sample-app's ServiceAccount
#
# Prereq: KUBECONFIG set, vault-0 pod Running.
#
set -euo pipefail
: "${KUBECONFIG:?Set KUBECONFIG first}"

NAMESPACE="dev"
SA_NAME="default"   # sample-app's Helm chart doesn't define a dedicated SA yet;
                     # using 'default' in the dev namespace for simplicity here.
SCRIPT_DIR="$(dirname "$0")"

vault_exec() {
  kubectl -n vault exec -i vault-0 -- sh -c "export VAULT_TOKEN=root-token-for-learning-only; $*"
}

echo "== Enabling KV v2 secrets engine =="
vault_exec "vault secrets enable -path=secret kv-v2" 2>/dev/null || echo "  (already enabled)"

echo "== Writing demo secret: secret/sample-app/config =="
vault_exec "vault kv put secret/sample-app/config api_key='demo-api-key-not-real' db_password='demo-password-not-real'"

echo "== Enabling Kubernetes auth method =="
vault_exec "vault auth enable kubernetes" 2>/dev/null || echo "  (already enabled)"

echo "== Configuring Kubernetes auth to trust this cluster's API =="
vault_exec "vault write auth/kubernetes/config \
  kubernetes_host=https://kubernetes.default.svc:443"

echo "== Uploading the app policy =="
kubectl -n vault cp "$SCRIPT_DIR/../policy/app-policy.hcl" vault-0:/tmp/app-policy.hcl
vault_exec "vault policy write sample-app-policy /tmp/app-policy.hcl"

echo "== Binding policy to the '${SA_NAME}' ServiceAccount in namespace '${NAMESPACE}' =="
vault_exec "vault write auth/kubernetes/role/sample-app \
  bound_service_account_names=${SA_NAME} \
  bound_service_account_namespaces=${NAMESPACE} \
  policies=sample-app-policy \
  ttl=1h"

echo ""
echo "== Done. Any pod running as ServiceAccount '${SA_NAME}' in '${NAMESPACE}' can now =="
echo "== authenticate to Vault role 'sample-app' and read secret/sample-app/config =="
