resource "google_compute_region_instance_group_manager" "tomcat" {
  name                      = "tomcat-prod-mig"
  base_instance_name        = "tomcat-prod"
  region                    = var.region
  wait_for_instances        = true
  wait_for_instances_status = "UPDATED"

  distribution_policy_zones = [
    "${var.region}-a",
    "${var.region}-b"
  ]

  version {
    instance_template = google_compute_instance_template.tomcat.self_link_unique
  }

  named_port {
    name = "http"
    port = 80
  }

  auto_healing_policies {
    health_check      = google_compute_health_check.liveness.id
    initial_delay_sec = 900
  }

  update_policy {
    type                  = "PROACTIVE"
    minimal_action        = "REPLACE"
    replacement_method    = "SUBSTITUTE"
    max_surge_fixed       = 2
    max_unavailable_fixed = 0
  }
}

resource "google_compute_region_autoscaler" "tomcat" {
  name   = "tomcat-prod-autoscaler"
  region = var.region

  target = google_compute_region_instance_group_manager.tomcat.id

  autoscaling_policy {
    min_replicas    = 2
    max_replicas    = 3
    cooldown_period = 300

    cpu_utilization {
      target = 0.60
    }
  }
}
