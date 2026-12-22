resource "google_dns_managed_zone" "tomcat_private" {
  name        = "tomcat-private-zone"
  dns_name    = "tomcat.test."
  description = "Private DNS zone for Enterprise Tomcat"
  visibility  = "private"

  private_visibility_config {
    networks {
      network_url = google_compute_network.production.id
    }
  }
}

resource "google_dns_record_set" "database" {
  name         = "db.${google_dns_managed_zone.tomcat_private.dns_name}"
  managed_zone = google_dns_managed_zone.tomcat_private.name
  type         = "A"
  ttl          = 300

  rrdatas = [
    google_sql_database_instance.mysql.private_ip_address
  ]
}
