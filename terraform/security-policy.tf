resource "google_compute_security_policy" "tomcat" {
  count       = var.enable_cloud_armor ? 1 : 0
  name        = "tomcat-access-policy"
  description = "Restrict access to the authorized lab client"
  type        = "CLOUD_ARMOR"

  rule {
    action   = "allow"
    priority = 1000

    match {
      versioned_expr = "SRC_IPS_V1"

      config {
        src_ip_ranges = [var.allowed_client_cidr]
      }
    }

    description = "Allow authorized client"
  }

  rule {
    action   = "deny(403)"
    priority = 2147483647

    match {
      versioned_expr = "SRC_IPS_V1"

      config {
        src_ip_ranges = ["*"]
      }
    }

    description = "Deny all other clients"
  }
}
