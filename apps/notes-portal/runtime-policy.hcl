# This policy is for the notes-portal service account in namespace apps only.
path "kv/data/apps/notes-portal/env" {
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
