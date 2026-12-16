resource "google_sql_database_instance" "mysql" {
  name             = "tomcat-prod-mysql"
  region           = var.region
  database_version = "MYSQL_8_4"

  deletion_protection = true

  depends_on = [
    google_service_networking_connection.private_services
  ]

  settings {
    edition           = "ENTERPRISE"
    tier              = "db-f1-micro"
    availability_type = "ZONAL"

    disk_type       = "PD_SSD"
    disk_size       = 10
    disk_autoresize = false

    ip_configuration {
      ipv4_enabled    = false
      private_network = google_compute_network.production.id
      ssl_mode        = "ENCRYPTED_ONLY"
    }

    backup_configuration {
      enabled            = true
      binary_log_enabled = true
      start_time         = "20:00"
    }

    user_labels = {
      environment = var.environment
      application = "tomcat"
    }
  }
}

resource "google_sql_database" "employee" {
  name     = "employee_db"
  instance = google_sql_database_instance.mysql.name
}
