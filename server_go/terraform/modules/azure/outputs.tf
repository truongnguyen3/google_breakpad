# Outputs for Azure deployment module

output "container_group_id" {
  description = "ID of the container group"
  value       = azurerm_container_group.app.id
}

output "container_ip" {
  description = "Public IP address of the container"
  value       = azurerm_container_group.app.ip_address
}

output "container_fqdn" {
  description = "FQDN of the container"
  value       = azurerm_container_group.app.fqdn
}

output "resource_group_name" {
  description = "Name of the resource group"
  value       = azurerm_resource_group.main.name
}

output "storage_account_name" {
  description = "Name of the storage account"
  value       = azurerm_storage_account.data.name
}

output "storage_account_primary_key" {
  description = "Primary access key for the storage account"
  value       = azurerm_storage_account.data.primary_access_key
  sensitive   = true
}

output "data_container_name" {
  description = "Name of the data storage container"
  value       = azurerm_storage_container.data.name
}

output "backup_container_name" {
  description = "Name of the backup storage container"
  value       = azurerm_storage_container.backups.name
}

output "database_share_name" {
  description = "Name of the database file share"
  value       = azurerm_storage_share.database.name
}

output "log_analytics_workspace_id" {
  description = "ID of the Log Analytics workspace"
  value       = azurerm_log_analytics_workspace.app.id
}

output "application_insights_instrumentation_key" {
  description = "Instrumentation key for Application Insights"
  value       = azurerm_application_insights.app.instrumentation_key
  sensitive   = true
}

output "application_insights_connection_string" {
  description = "Connection string for Application Insights"
  value       = azurerm_application_insights.app.connection_string
  sensitive   = true
}
