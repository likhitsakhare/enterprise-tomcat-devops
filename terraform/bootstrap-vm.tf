resource "google_compute_instance" "bootstrap" {
  name         = "tomcat-bootstrap-vm"
  machine_type = "e2-medium"
  zone         = "${var.region}-a"

  tags = ["tomcat-app"]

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
    email  = google_service_account.tomcat.email
    scopes = ["cloud-platform"]
  }

  metadata = merge(
    local.tomcat_metadata,
    {
      enable-oslogin         = "TRUE"
      block-project-ssh-keys = "TRUE"
    }
  )

  shielded_instance_config {
    enable_secure_boot          = true
    enable_vtpm                 = true
    enable_integrity_monitoring = true
  }

  labels = {
    environment = var.environment
    application = "tomcat"
    purpose     = "bootstrap"
  }

  allow_stopping_for_update = true

  depends_on = [
    google_compute_router_nat.production
  ]
}
