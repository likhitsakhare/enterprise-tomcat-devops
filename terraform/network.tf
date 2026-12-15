resource "google_compute_network" "production" {
  name                    = var.vpc_name
  auto_create_subnetworks = false
  routing_mode            = "REGIONAL"

  description = "Enterprise Tomcat production network"
}

resource "google_compute_subnetwork" "application" {
  name          = "tomcat-prod-subnet"
  ip_cidr_range = var.subnet_cidr
  region        = var.region

  network = google_compute_network.production.id

  private_ip_google_access = true
}
