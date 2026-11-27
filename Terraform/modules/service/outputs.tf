output "service_id" {
  description = "Terraform-managed example service identifier."
  value       = terraform_data.service.id
}

output "service" {
  description = "Service metadata recorded in Terraform state."
  value       = terraform_data.service.output
}
