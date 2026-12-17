resource "google_compute_global_address" "load_balancer" {
  name = "tomcat-lb-ip"
}

resource "google_compute_backend_service" "tomcat" {
  name                  = "tomcat-backend-service"
  protocol              = "HTTP"
  port_name             = "http"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  timeout_sec           = 30

  health_checks = [
    google_compute_health_check.readiness.id
  ]

  security_policy = var.enable_cloud_armor ? google_compute_security_policy.tomcat[0].id : null

  custom_request_headers = [
    "X-Lab-Client-IP:{client_ip_address}"
  ]

  backend {
    group = google_compute_region_instance_group_manager.tomcat.instance_group

    balancing_mode  = "UTILIZATION"
    max_utilization = 0.8
    capacity_scaler = 1.0
  }

  log_config {
    enable      = true
    sample_rate = 1.0
  }

  connection_draining_timeout_sec = 60
}

resource "google_compute_url_map" "tomcat" {
  name            = "tomcat-url-map"
  default_service = google_compute_backend_service.tomcat.id
}

resource "google_compute_target_http_proxy" "tomcat" {
  name    = "tomcat-http-proxy"
  url_map = google_compute_url_map.tomcat.id
}

resource "google_compute_global_forwarding_rule" "tomcat" {
  count                 = var.enable_public_frontend ? 1 : 0
  name                  = "tomcat-http-forwarding-rule"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  network_tier          = "PREMIUM"

  ip_address = google_compute_global_address.load_balancer.address
  port_range = "80"
  target     = google_compute_target_http_proxy.tomcat.id
}
