resource "google_service_account" "tomcat" {
  account_id   = "tomcat-prod-sa"
  display_name = "Tomcat Production Service Account"
  description  = "Runtime identity for production Tomcat VMs"
}

resource "google_project_iam_member" "logging" {
  project = var.project_id
  role    = "roles/logging.logWriter"

  member = "serviceAccount:${google_service_account.tomcat.email}"
}

resource "google_project_iam_member" "monitoring" {
  project = var.project_id
  role    = "roles/monitoring.metricWriter"

  member = "serviceAccount:${google_service_account.tomcat.email}"
}
