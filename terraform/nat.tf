resource "google_compute_router" "production" {
  name    = "tomcat-prod-router"
  region  = var.region
  network = google_compute_network.production.id
}

resource "google_compute_router_nat" "production" {
  name   = "tomcat-prod-nat"
  router = google_compute_router.production.name
  region = var.region

  nat_ip_allocate_option = "AUTO_ONLY"

  source_subnetwork_ip_ranges_to_nat = "LIST_OF_SUBNETWORKS"

  subnetwork {
    name                    = google_compute_subnetwork.application.id
    source_ip_ranges_to_nat = ["ALL_IP_RANGES"]
  }

  subnetwork {
    name                    = google_compute_subnetwork.gke.self_link
    source_ip_ranges_to_nat = ["ALL_IP_RANGES"]
  }

  log_config {
    enable = true
    filter = "ERRORS_ONLY"
  }
}
