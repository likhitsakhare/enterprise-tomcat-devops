resource "google_secret_manager_secret" "database_password" {
  secret_id = "tomcat-db-password"

  replication {
    auto {}
  }

  labels = {
    environment = var.environment
    application = "tomcat"
  }
}

resource "google_secret_manager_secret_iam_member" "database_access" {
  secret_id = google_secret_manager_secret.database_password.id
  role      = "roles/secretmanager.secretAccessor"

  member = "serviceAccount:${google_service_account.tomcat.email}"
}
