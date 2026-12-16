resource "google_artifact_registry_repository" "war" {
  location      = var.region
  repository_id = "tomcat-war-repo"
  description   = "Versioned Tomcat WAR artifacts"
  format        = "GENERIC"
}

resource "google_artifact_registry_repository" "docker" {
  location      = var.region
  repository_id = "tomcat-docker-repo"
  description   = "Employee application Docker images"
  format        = "DOCKER"

  docker_config {
    immutable_tags = true
  }
}

resource "google_artifact_registry_repository_iam_member" "war_reader" {
  location   = var.region
  repository = google_artifact_registry_repository.war.name
  role       = "roles/artifactregistry.reader"

  member = "serviceAccount:${google_service_account.tomcat.email}"
}

resource "google_artifact_registry_repository_iam_member" "docker_reader" {
  location   = var.region
  repository = google_artifact_registry_repository.docker.name
  role       = "roles/artifactregistry.reader"

  member = "serviceAccount:${google_service_account.tomcat.email}"
}
