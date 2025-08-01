# Variables for Azure deployment module

variable "app_name" {
  description = "Name of the application"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "location" {
  description = "Azure location"
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group"
  type        = string
}

variable "app_port" {
  description = "Application port"
  type        = number
}

variable "app_image" {
  description = "Docker image for the application"
  type        = string
}

variable "app_cpu" {
  description = "CPU allocation in millicores"
  type        = number
}

variable "app_memory" {
  description = "Memory allocation in MB"
  type        = number
}

variable "allowed_cidr_blocks" {
  description = "CIDR blocks allowed to access the application"
  type        = list(string)
}

variable "app_config" {
  description = "Application configuration"
  type        = map(string)
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}
