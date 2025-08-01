# Deployment modules based on target platform

# AWS deployment module
module "aws_deployment" {
  count  = var.deployment_target == "aws" ? 1 : 0
  source = "./modules/aws"

  app_name              = local.app_name
  environment           = var.environment
  aws_region            = var.aws_region
  instance_type         = var.aws_instance_type
  vpc_cidr              = var.aws_vpc_cidr
  app_port              = var.app_port
  app_image             = var.app_image
  database_volume_size  = var.database_volume_size
  data_volume_size      = var.data_volume_size
  allowed_cidr_blocks   = var.allowed_cidr_blocks
  enable_https          = var.enable_https
  domain_name           = var.domain_name
  app_config            = var.app_config
  
  tags = local.common_tags
}

# Google Cloud deployment module
module "gcp_deployment" {
  count  = var.deployment_target == "gcp" ? 1 : 0
  source = "./modules/gcp"

  app_name         = local.app_name
  environment      = var.environment
  project_id       = var.gcp_project_id
  region           = var.gcp_region
  app_port         = var.app_port
  app_image        = var.app_image
  app_cpu          = var.app_cpu
  app_memory       = var.app_memory
  app_config       = var.app_config
  
  labels = local.common_tags
}

# Azure deployment module
module "azure_deployment" {
  count  = var.deployment_target == "azure" ? 1 : 0
  source = "./modules/azure"

  app_name                = local.app_name
  environment             = var.environment
  location                = var.azure_location
  resource_group_name     = var.azure_resource_group_name
  app_port                = var.app_port
  app_image               = var.app_image
  app_cpu                 = var.app_cpu
  app_memory              = var.app_memory
  allowed_cidr_blocks     = var.allowed_cidr_blocks
  app_config              = var.app_config
  
  tags = local.common_tags
}
