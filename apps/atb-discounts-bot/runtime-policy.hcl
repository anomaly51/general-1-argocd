# This policy is for the atb-discounts-bot service account in namespace apps only.
path "kv/data/apps/atb-discounts-bot" {
  capabilities = ["read"]
}
path "kv/data/apps/registry" {
  capabilities = ["read"]
}
# Vault Secrets Operator validates and renews its own cached client token.
path "auth/token/lookup-self" {
  capabilities = ["read"]
}
path "auth/token/renew-self" {
  capabilities = ["update"]
}
path "auth/token/revoke-self" {
  capabilities = ["update"]
}
