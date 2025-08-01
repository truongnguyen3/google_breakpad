# Variables for GCP deployment module

variable "app_name" {
  description = "Name of the application"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "project_id" {
  description = "Google Cloud Project ID"
  type        = string
}

variable "region" {
  description = "Google Cloud region"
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

variable "app_config" {
  description = "Application configuration"
  type        = map(string)
}

variable "labels" {
  description = "Labels to apply to resources"
  type        = map(string)
  default     = {}
}
