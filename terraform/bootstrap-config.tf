locals {
  application_version = "v1.0.1"

  tomcat_metadata = {
    startup-script = file("${path.module}/../scripts/bootstrap.sh")

    allowed-client-ip = split("/", var.allowed_client_cidr)[0]
    app-region        = var.region
    app-version       = local.application_version
    db-host           = google_sql_database_instance.mysql.private_ip_address
    db-secret         = google_secret_manager_secret.database_password.secret_id
    war-repo          = google_artifact_registry_repository.war.repository_id

    db-ca = google_sql_database_instance.mysql.server_ca_cert[0].cert
  }
}
