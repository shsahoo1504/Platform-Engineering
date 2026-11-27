resource "terraform_data" "service" {
  input = {
    name        = var.name
    team        = var.team
    environment = var.environment
    release     = var.release
    managed_by  = "terraform"
  }
}