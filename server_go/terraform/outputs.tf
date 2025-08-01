# Output values for Breakpad Go Server deployment

output "application_url" {
  description = "URL to access the application"
  value = var.deployment_target == "aws" ? (
    var.enable_https ? "https://${module.aws_deployment[0].load_balancer_dns}" : "http://${module.aws_deployment[0].load_balancer_dns}"
  ) : var.deployment_target == "gcp" ? (
    "https://${module.gcp_deployment[0].service_url}"
  ) : var.deployment_target == "azure" ? (
    "http://${module.azure_deployment[0].container_ip}:${var.app_port}"
  ) : "http://localhost:${var.app_port}"
}

output "dashboard_url" {
  description = "URL to access the web dashboard"
  value = "${local.application_url}"
}

output "upload_endpoint" {
  description = "Endpoint for crash report uploads"
  value = "${local.application_url}/api/upload"
}

output "deployment_info" {
  description = "Deployment information"
  value = {
    target      = var.deployment_target
    environment = var.environment
    region = var.deployment_target == "aws" ? var.aws_region : (
      var.deployment_target == "gcp" ? var.gcp_region : (
        var.deployment_target == "azure" ? var.azure_location : "local"
      )
    )
    app_port = var.app_port
  }
}

# AWS specific outputs
output "aws_instance_id" {
  description = "AWS EC2 instance ID"
  value       = var.deployment_target == "aws" ? module.aws_deployment[0].instance_id : null
}

output "aws_security_group_id" {
  description = "AWS security group ID"
  value       = var.deployment_target == "aws" ? module.aws_deployment[0].security_group_id : null
}

output "aws_load_balancer_arn" {
  description = "AWS load balancer ARN"
  value       = var.deployment_target == "aws" ? module.aws_deployment[0].load_balancer_arn : null
}

# GCP specific outputs
output "gcp_service_name" {
  description = "Google Cloud Run service name"
  value       = var.deployment_target == "gcp" ? module.gcp_deployment[0].service_name : null
}

output "gcp_service_url" {
  description = "Google Cloud Run service URL"
  value       = var.deployment_target == "gcp" ? module.gcp_deployment[0].service_url : null
}

# Azure specific outputs
output "azure_container_group_id" {
  description = "Azure container group ID"
  value       = var.deployment_target == "azure" ? module.azure_deployment[0].container_group_id : null
}

output "azure_container_ip" {
  description = "Azure container public IP"
  value       = var.deployment_target == "azure" ? module.azure_deployment[0].container_ip : null
}

# Local variable for reuse
locals {
  application_url = var.deployment_target == "aws" ? (
    var.enable_https ? "https://${try(module.aws_deployment[0].load_balancer_dns, "pending")}" : "http://${try(module.aws_deployment[0].load_balancer_dns, "pending")}"
  ) : var.deployment_target == "gcp" ? (
    try(module.gcp_deployment[0].service_url, "pending")
  ) : var.deployment_target == "azure" ? (
    "http://${try(module.azure_deployment[0].container_ip, "pending")}:${var.app_port}"
  ) : "http://localhost:${var.app_port}"
}
