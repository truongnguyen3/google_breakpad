# Variables for Breakpad Go Server Terraform deployment

variable "deployment_target" {
  description = "Target deployment platform"
  type        = string
  default     = "aws"
  validation {
    condition = contains(["aws", "gcp", "azure", "local"], var.deployment_target)
    error_message = "Deployment target must be one of: aws, gcp, azure, local."
  }
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "app_port" {
  description = "Port the application runs on"
  type        = number
  default     = 8080
}

variable "app_image" {
  description = "Docker image for the application"
  type        = string
  default     = "breakpad-server:latest"
}

variable "app_cpu" {
  description = "CPU allocation (in millicores for containers)"
  type        = number
  default     = 500
}

variable "app_memory" {
  description = "Memory allocation (in MB)"
  type        = number
  default     = 512
}

variable "database_volume_size" {
  description = "Size of the database volume in GB"
  type        = number
  default     = 10
}

variable "data_volume_size" {
  description = "Size of the data volume in GB"
  type        = number
  default     = 20
}

# AWS specific variables
variable "aws_region" {
  description = "AWS region for deployment"
  type        = string
  default     = "us-west-2"
}

variable "aws_instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.small"
}

variable "aws_vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

# GCP specific variables
variable "gcp_project_id" {
  description = "Google Cloud Project ID"
  type        = string
  default     = ""
}

variable "gcp_region" {
  description = "Google Cloud region"
  type        = string
  default     = "us-central1"
}

# Azure specific variables
variable "azure_location" {
  description = "Azure location"
  type        = string
  default     = "East US"
}

variable "azure_resource_group_name" {
  description = "Azure resource group name"
  type        = string
  default     = "breakpad-rg"
}

# Security variables
variable "allowed_cidr_blocks" {
  description = "CIDR blocks allowed to access the application"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "enable_https" {
  description = "Enable HTTPS/SSL"
  type        = bool
  default     = true
}

variable "domain_name" {
  description = "Domain name for the application (optional)"
  type        = string
  default     = ""
}

# Application configuration
variable "app_config" {
  description = "Application configuration as a map"
  type        = map(string)
  default = {
    log_level     = "info"
    debug         = "false"
    retain_days   = "90"
    cleanup_hours = "24"
    page_size     = "20"
    max_file_size = "100"
    workers       = "2"
  }
}
