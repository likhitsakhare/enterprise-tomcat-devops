resource "google_compute_health_check" "readiness" {
  name = "tomcat-readiness-check"

  check_interval_sec  = 10
  timeout_sec         = 5
  healthy_threshold   = 2
  unhealthy_threshold = 3

  http_health_check {
    port         = 80
    request_path = "/employee/health/ready"
  }
}

resource "google_compute_health_check" "liveness" {
  name = "tomcat-liveness-check"

  check_interval_sec  = 30
  timeout_sec         = 10
  healthy_threshold   = 2
  unhealthy_threshold = 5

  http_health_check {
    port         = 80
    request_path = "/employee/health/live"
  }
}
