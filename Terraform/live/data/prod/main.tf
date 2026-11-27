module "service" {
  source = "../../../modules/service"

  name        = "data"
  team        = "data-team"
  environment = "prod"
  release     = "demo-v1"
}
