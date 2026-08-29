# app-policy.hcl — least-privilege: the sample-app can only READ its own
# secret path, nothing else in Vault. Applied via configure-vault.sh.
path "secret/data/sample-app/*" {
  capabilities = ["read"]
}
