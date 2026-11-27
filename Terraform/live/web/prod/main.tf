module "service" {
  source = "../../../modules/service"

  name        = "web"
  team        = "web-team"
  environment = "prod"
  release     = "demo-v1"
}
