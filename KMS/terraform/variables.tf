variable "vault_addr" {
  description = "Vault API address reachable by the Terraform process."
  type        = string
  default     = "http://127.0.0.1:8200"
}

variable "payments_policy" {
  description = "Policy attached to the payments AppRole."
  type        = string
  default     = <<-EOT
    path "kv/data/prod/payments/*" {
      capabilities = ["read"]
    }

    path "pki/issue/payments" {
      capabilities = ["create", "update"]
    }
  EOT
}
