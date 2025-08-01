# Terraform configuration for Breakpad Go Server deployment
# Supports multiple deployment targets: AWS EC2, Google Cloud Run, Azure Container Instances

terraform {
  required_version = ">= 1.0"
  
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    google = {
      source  = "hashicorp/google"
      version = "~> 4.0"
    }
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

# Local variables
locals {
  app_name = "breakpad-server"
  app_port = var.app_port
  
  common_tags = {
    Application = local.app_name
    Environment = var.environment
    ManagedBy   = "terraform"
    Project     = "breakpad"
  }
}

# Data sources for current user/account info
data "aws_caller_identity" "current" {
  count = var.deployment_target == "aws" ? 1 : 0
}

data "aws_region" "current" {
  count = var.deployment_target == "aws" ? 1 : 0
}
