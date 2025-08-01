# Azure deployment module for Breakpad Go Server

terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }
}

# Configure Azure provider
provider "azurerm" {
  features {}
}

# Resource Group
resource "azurerm_resource_group" "main" {
  name     = var.resource_group_name
  location = var.location
  
  tags = var.tags
}

# Storage Account for persistent data
resource "azurerm_storage_account" "data" {
  name                     = "${replace(var.app_name, "-", "")}data${random_string.suffix.result}"
  resource_group_name      = azurerm_resource_group.main.name
  location                 = azurerm_resource_group.main.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  
  blob_properties {
    versioning_enabled = true
    
    delete_retention_policy {
      days = 30
    }
  }
  
  tags = var.tags
}

# Random suffix for storage account name
resource "random_string" "suffix" {
  length  = 4
  special = false
  upper   = false
}

# Storage Container for application data
resource "azurerm_storage_container" "data" {
  name                  = "breakpad-data"
  storage_account_name  = azurerm_storage_account.data.name
  container_access_type = "private"
}

# Storage Container for database backups
resource "azurerm_storage_container" "backups" {
  name                  = "breakpad-backups"
  storage_account_name  = azurerm_storage_account.data.name
  container_access_type = "private"
}

# File Share for SQLite database
resource "azurerm_storage_share" "database" {
  name                 = "breakpad-database"
  storage_account_name = azurerm_storage_account.data.name
  quota                = 10
}

# Network Security Group
resource "azurerm_network_security_group" "app" {
  name                = "${var.app_name}-nsg"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  
  security_rule {
    name                       = "HTTP"
    priority                   = 1001
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefixes    = var.allowed_cidr_blocks
    destination_address_prefix = "*"
  }
  
  security_rule {
    name                       = "HTTPS"
    priority                   = 1002
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefixes    = var.allowed_cidr_blocks
    destination_address_prefix = "*"
  }
  
  security_rule {
    name                       = "AppPort"
    priority                   = 1003
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = tostring(var.app_port)
    source_address_prefixes    = var.allowed_cidr_blocks
    destination_address_prefix = "*"
  }
  
  tags = var.tags
}

# Container Instance
resource "azurerm_container_group" "app" {
  name                = "${var.app_name}-ci"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  ip_address_type     = "Public"
  dns_name_label      = "${var.app_name}-${var.environment}"
  os_type             = "Linux"
  
  container {
    name   = var.app_name
    image  = var.app_image
    cpu    = var.app_cpu / 1000.0  # Convert millicores to cores
    memory = var.app_memory / 1024.0  # Convert MB to GB
    
    ports {
      port     = var.app_port
      protocol = "TCP"
    }
    
    environment_variables = merge(
      {
        PORT               = tostring(var.app_port)
        AZURE_STORAGE_ACCOUNT = azurerm_storage_account.data.name
        DATA_CONTAINER     = azurerm_storage_container.data.name
        BACKUP_CONTAINER   = azurerm_storage_container.backups.name
      },
      { for k, v in var.app_config : upper(k) => v }
    )
    
    secure_environment_variables = {
      AZURE_STORAGE_KEY = azurerm_storage_account.data.primary_access_key
    }
    
    volume {
      name                 = "database"
      mount_path           = "/app/database"
      read_only            = false
      share_name           = azurerm_storage_share.database.name
      storage_account_name = azurerm_storage_account.data.name
      storage_account_key  = azurerm_storage_account.data.primary_access_key
    }
    
    liveness_probe {
      http_get {
        path   = "/health"
        port   = var.app_port
        scheme = "Http"
      }
      initial_delay_seconds = 60
      period_seconds       = 30
      timeout_seconds      = 5
      failure_threshold    = 3
    }
    
    readiness_probe {
      http_get {
        path   = "/health"
        port   = var.app_port
        scheme = "Http"
      }
      initial_delay_seconds = 30
      period_seconds       = 10
      timeout_seconds      = 5
      failure_threshold    = 3
    }
  }
  
  tags = var.tags
}

# Log Analytics Workspace for monitoring
resource "azurerm_log_analytics_workspace" "app" {
  name                = "${var.app_name}-logs"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
  
  tags = var.tags
}

# Application Insights for monitoring
resource "azurerm_application_insights" "app" {
  name                = "${var.app_name}-insights"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  workspace_id        = azurerm_log_analytics_workspace.app.id
  application_type    = "web"
  
  tags = var.tags
}
