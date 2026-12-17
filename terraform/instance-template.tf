resource "google_compute_instance_template" "tomcat" {
  name_prefix  = "tomcat-prod-template-"
  machine_type = "e2-medium"
  region       = var.region

  tags = ["tomcat-app"]

  disk {
    source_image = "ubuntu-os-cloud/ubuntu-2204-lts"
    auto_delete  = true
    boot         = true
    disk_size_gb = 20
    disk_type    = "pd-balanced"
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
  }

  lifecycle {
    create_before_destroy = true
  }

  depends_on = [
    google_compute_router_nat.production
  ]
}
