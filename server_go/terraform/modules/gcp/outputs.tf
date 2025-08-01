# Outputs for GCP deployment module

output "service_name" {
  description = "Name of the Cloud Run service"
  value       = google_cloud_run_service.app.name
}

output "service_url" {
  description = "URL of the Cloud Run service"
  value       = google_cloud_run_service.app.status[0].url
}

output "service_account_email" {
  description = "Email of the service account"
  value       = google_service_account.app.email
}

output "data_bucket_name" {
  description = "Name of the data storage bucket"
  value       = google_storage_bucket.data.name
}

output "backup_bucket_name" {
  description = "Name of the backup storage bucket"
  value       = google_storage_bucket.database_backups.name
}

output "data_bucket_url" {
  description = "URL of the data storage bucket"
  value       = google_storage_bucket.data.url
}

output "backup_bucket_url" {
  description = "URL of the backup storage bucket"
  value       = google_storage_bucket.database_backups.url
}

output "cleanup_job_name" {
  description = "Name of the cleanup Cloud Scheduler job"
  value       = google_cloud_scheduler_job.cleanup.name
}
