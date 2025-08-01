# Google Cloud Platform deployment module for Breakpad Go Server

terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 4.0"
    }
  }
}

# Configure Google provider
provider "google" {
  project = var.project_id
  region  = var.region
}

# Enable required APIs
resource "google_project_service" "apis" {
  for_each = toset([
    "run.googleapis.com",
    "cloudbuild.googleapis.com",
    "containerregistry.googleapis.com",
    "storage.googleapis.com"
  ])
  
  project = var.project_id
  service = each.value
  
  disable_dependent_services = true
}

# Cloud Storage bucket for persistent data
resource "google_storage_bucket" "data" {
  name     = "${var.project_id}-${var.app_name}-data"
  location = var.region
  
  uniform_bucket_level_access = true
  
  versioning {
    enabled = true
  }
  
  lifecycle_rule {
    condition {
      age = 90
    }
    action {
      type = "Delete"
    }
  }
  
  labels = var.labels
}

# Cloud Storage bucket for database backups
resource "google_storage_bucket" "database_backups" {
  name     = "${var.project_id}-${var.app_name}-db-backups"
  location = var.region
  
  uniform_bucket_level_access = true
  
  versioning {
    enabled = true
  }
  
  lifecycle_rule {
    condition {
      age = 30
    }
    action {
      type = "Delete"
    }
  }
  
  labels = var.labels
}

# Service Account for Cloud Run
resource "google_service_account" "app" {
  account_id   = "${var.app_name}-sa"
  display_name = "Breakpad Server Service Account"
  description  = "Service account for Breakpad Go Server"
}

# IAM binding for Cloud Storage
resource "google_storage_bucket_iam_member" "data_admin" {
  bucket = google_storage_bucket.data.name
  role   = "roles/storage.admin"
  member = "serviceAccount:${google_service_account.app.email}"
}

resource "google_storage_bucket_iam_member" "backup_admin" {
  bucket = google_storage_bucket.database_backups.name
  role   = "roles/storage.admin"
  member = "serviceAccount:${google_service_account.app.email}"
}

# Cloud Run service
resource "google_cloud_run_service" "app" {
  name     = var.app_name
  location = var.region
  
  template {
    metadata {
      labels = var.labels
      annotations = {
        "autoscaling.knative.dev/maxScale" = "10"
        "autoscaling.knative.dev/minScale" = "1"
        "run.googleapis.com/cpu-throttling" = "false"
      }
    }
    
    spec {
      container_concurrency = 100
      service_account_name  = google_service_account.app.email
      
      containers {
        image = var.app_image
        
        ports {
          container_port = var.app_port
        }
        
        env {
          name  = "PORT"
          value = tostring(var.app_port)
        }
        
        env {
          name  = "GCP_PROJECT_ID"
          value = var.project_id
        }
        
        env {
          name  = "DATA_BUCKET"
          value = google_storage_bucket.data.name
        }
        
        env {
          name  = "BACKUP_BUCKET"
          value = google_storage_bucket.database_backups.name
        }
        
        dynamic "env" {
          for_each = var.app_config
          content {
            name  = upper(env.key)
            value = env.value
          }
        }
        
        resources {
          limits = {
            cpu    = "${var.app_cpu}m"
            memory = "${var.app_memory}Mi"
          }
        }
        
        startup_probe {
          http_get {
            path = "/health"
            port = var.app_port
          }
          initial_delay_seconds = 30
          timeout_seconds       = 5
          period_seconds       = 10
          failure_threshold    = 3
        }
        
        liveness_probe {
          http_get {
            path = "/health"
            port = var.app_port
          }
          initial_delay_seconds = 60
          timeout_seconds       = 5
          period_seconds       = 30
          failure_threshold    = 3
        }
      }
    }
  }
  
  traffic {
    percent         = 100
    latest_revision = true
  }
  
  depends_on = [google_project_service.apis]
}

# IAM policy for public access
resource "google_cloud_run_service_iam_member" "public" {
  location = google_cloud_run_service.app.location
  project  = google_cloud_run_service.app.project
  service  = google_cloud_run_service.app.name
  role     = "roles/run.invoker"
  member   = "allUsers"
}

# Cloud Scheduler job for cleanup (optional)
resource "google_cloud_scheduler_job" "cleanup" {
  name     = "${var.app_name}-cleanup"
  region   = var.region
  schedule = "0 2 * * *" # Daily at 2 AM
  
  http_target {
    uri         = "${google_cloud_run_service.app.status[0].url}/api/cleanup"
    http_method = "POST"
    
    oidc_token {
      service_account_email = google_service_account.app.email
    }
  }
  
  depends_on = [google_project_service.apis]
}
