resource "google_service_account" "monitoring" {
  account_id   = "tomcat-monitor-sa"
  display_name = "Tomcat Monitoring Service Account"
}

resource "google_project_iam_member" "monitoring_compute_viewer" {
  project = "tomcat-project-516306"
  role    = "roles/compute.viewer"
  member  = "serviceAccount:${google_service_account.monitoring.email}"
}

resource "google_compute_firewall" "allow_monitoring" {
  name      = "tomcat-allow-monitoring"
  network   = google_compute_network.production.id
  direction = "INGRESS"

  source_service_accounts = [
    google_service_account.monitoring.email
  ]

  target_service_accounts = [
    google_service_account.tomcat.email
  ]

  allow {
    protocol = "tcp"
    ports    = ["80", "9100", "9404"]
  }
}

resource "google_compute_instance" "monitoring" {
  name         = "tomcat-monitoring-vm"
  machine_type = "e2-medium"
  zone         = "${var.region}-a"

  tags = ["tomcat-monitoring"]

  boot_disk {
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2204-lts"
      size  = 20
      type  = "pd-balanced"
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.application.id
  }

  service_account {
    email  = google_service_account.monitoring.email
    scopes = ["cloud-platform"]
  }

  metadata = {
    enable-oslogin         = "TRUE"
    block-project-ssh-keys = "TRUE"
  }

  shielded_instance_config {
    enable_secure_boot          = true
    enable_vtpm                 = true
    enable_integrity_monitoring = true
  }

  labels = {
    environment = var.environment
    application = "monitoring"
    purpose     = "monitoring"
  }

  allow_stopping_for_update = true

  depends_on = [
    google_compute_router_nat.production,
    google_project_iam_member.monitoring_compute_viewer
  ]
}
