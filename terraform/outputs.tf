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
