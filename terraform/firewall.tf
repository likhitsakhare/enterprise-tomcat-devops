resource "google_compute_firewall" "allow_iap_ssh" {
  name      = "tomcat-allow-iap-ssh"
  network   = google_compute_network.production.name
  direction = "INGRESS"
  priority  = 1000

  source_ranges = ["35.235.240.0/20"]

  target_tags = ["tomcat-app", "tomcat-monitoring"]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
}

resource "google_compute_firewall" "allow_lb_health" {
  name      = "tomcat-allow-lb-health"
  network   = google_compute_network.production.name
  direction = "INGRESS"
  priority  = 1000

  source_ranges = [
    "35.191.0.0/16",
    "130.211.0.0/22"
  ]

  target_tags = ["tomcat-app"]

  allow {
    protocol = "tcp"
    ports    = ["80"]
  }
}
