module "service" {
  source = "../../../modules/service"

  name        = "demo"
  team        = "web-team"
  environment = "staging"
  release     = "demo-v1"
}
