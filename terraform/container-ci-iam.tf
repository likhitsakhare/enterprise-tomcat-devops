resource "google_artifact_registry_repository_iam_member" "docker_ci_writer" {
  project    = "tomcat-project-516306"
  location   = google_artifact_registry_repository.docker.location
  repository = google_artifact_registry_repository.docker.repository_id
  role       = "roles/artifactregistry.writer"
  member     = "serviceAccount:github-ci-sa@tomcat-project-516306.iam.gserviceaccount.com"
}
