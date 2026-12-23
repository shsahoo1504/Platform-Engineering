resource "vault_policy" "payments" {
  name   = "payments"
  policy = var.payments_policy
}

resource "vault_approle_auth_backend_role" "payments" {
  backend        = "approle"
  role_name      = "payments"
  token_policies = [vault_policy.payments.name]

  token_ttl               = 900
  token_max_ttl           = 1800
  secret_id_ttl           = 604800
  secret_id_num_uses      = 0
  token_no_default_policy = true
}

resource "vault_pki_secret_backend_role" "payments" {
  backend            = "pki"
  name               = "payments"
  allowed_domains    = ["payments.internal"]
  allow_subdomains   = true
  allow_bare_domains = true
  allow_localhost    = false
  server_flag        = true
  client_flag        = false
  generate_lease     = false
  max_ttl            = 2592000
}
