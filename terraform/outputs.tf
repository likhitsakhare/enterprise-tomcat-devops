output "vpc_name" {
  description = "Production VPC name"
  value       = google_compute_network.production.name
}

output "vpc_id" {
  description = "Production VPC ID"
  value       = google_compute_network.production.id
}

output "subnet_name" {
  description = "Production subnet name"
  value       = google_compute_subnetwork.application.name
}

output "subnet_cidr" {
  description = "Production subnet CIDR"
  value       = google_compute_subnetwork.application.ip_cidr_range
}

output "service_account_email" {
  description = "Tomcat runtime service account"
  value       = google_service_account.tomcat.email
}

output "cloud_sql_private_ip" {
  description = "Cloud SQL private IP address"
  value       = google_sql_database_instance.mysql.private_ip_address
}

output "cloud_sql_connection_name" {
  description = "Cloud SQL connection name"
  value       = google_sql_database_instance.mysql.connection_name
}

output "war_repository" {
  value = google_artifact_registry_repository.war.repository_id
}

output "docker_repository_url" {
  value = "${var.region}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.docker.repository_id}"
}

output "database_secret_id" {
  value = google_secret_manager_secret.database_password.secret_id
}

output "production_mig" {
  value = google_compute_region_instance_group_manager.tomcat.name
}

output "load_balancer_ip" {
  value = google_compute_global_address.load_balancer.address
}

output "application_url" {
  value = "http://${google_compute_global_address.load_balancer.address}/employee/"
}
