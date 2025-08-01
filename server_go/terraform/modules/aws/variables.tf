# Variables for AWS deployment module

variable "app_name" {
  description = "Name of the application"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "aws_region" {
  description = "AWS region"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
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

variable "database_volume_size" {
  description = "Size of database volume in GB"
  type        = number
}

variable "data_volume_size" {
  description = "Size of data volume in GB"
  type        = number
}

variable "allowed_cidr_blocks" {
  description = "CIDR blocks allowed to access the application"
  type        = list(string)
}

variable "enable_https" {
  description = "Enable HTTPS/SSL"
  type        = bool
}

variable "domain_name" {
  description = "Domain name for SSL certificate"
  type        = string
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
