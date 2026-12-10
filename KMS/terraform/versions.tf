terraform {
  required_version = ">= 1.5.0"

  required_providers {
    vault = {
      source  = "hashicorp/vault"
      version = ">= 4.0.0, < 6.0.0"
    }
  }
}

provider "vault" {
  address = var.vault_addr
  # Authentication is supplied through VAULT_TOKEN in the environment.
}
