output "approle_name" {
  description = "AppRole managed for the Payments service."
  value       = vault_approle_auth_backend_role.payments.role_name
}

output "pki_role_name" {
  description = "PKI role used for Payments certificates."
  value       = vault_pki_secret_backend_role.payments.name
}
