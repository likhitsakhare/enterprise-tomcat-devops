# Dedicated GKE subnet
resource "google_compute_subnetwork" "gke" {
  name                     = "tomcat-gke-subnet"
  project                  = "tomcat-project-516306"
  region                   = "asia-south1"
  network                  = google_compute_network.production.id
  ip_cidr_range            = "10.30.0.0/24"
  private_ip_google_access = true

  secondary_ip_range {
    range_name    = "gke-pods"
    ip_cidr_range = "10.31.0.0/20"
  }

  secondary_ip_range {
    range_name    = "gke-services"
    ip_cidr_range = "10.32.0.0/24"
  }
}

# Dedicated node service account
resource "google_service_account" "gke_nodes" {
  project      = "tomcat-project-516306"
  account_id   = "tomcat-gke-node-sa"
  display_name = "Tomcat GKE Node Service Account"
}

# Permissions for GKE node operations
resource "google_project_iam_member" "gke_node_permissions" {
  project = "tomcat-project-516306"
  role    = "roles/container.defaultNodeServiceAccount"
  member  = "serviceAccount:${google_service_account.gke_nodes.email}"
}

# Permission to pull Docker images
resource "google_artifact_registry_repository_iam_member" "gke_reader" {
  project    = "tomcat-project-516306"
  location   = "asia-south1"
  repository = "tomcat-docker-repo"
  role       = "roles/artifactregistry.reader"
  member     = "serviceAccount:${google_service_account.gke_nodes.email}"
}

# GKE cluster
resource "google_container_cluster" "tomcat" {
  name                     = "tomcat-gke-cluster"
  project                  = "tomcat-project-516306"
  location                 = "asia-south1-a"
  network                  = google_compute_network.production.id
  subnetwork               = google_compute_subnetwork.gke.id
  networking_mode          = "VPC_NATIVE"
  remove_default_node_pool = true
  initial_node_count       = 1
  deletion_protection      = false

  release_channel {
    channel = "REGULAR"
  }

  ip_allocation_policy {
    cluster_secondary_range_name  = "gke-pods"
    services_secondary_range_name = "gke-services"
  }

  private_cluster_config {
    enable_private_nodes = true
  }

  control_plane_endpoints_config {
    dns_endpoint_config {
      allow_external_traffic = true
    }

    ip_endpoints_config {
      enabled = false
    }
  }

  workload_identity_config {
    workload_pool = "tomcat-project-516306.svc.id.goog"
  }

  node_config {
    machine_type    = "e2-standard-2"
    service_account = google_service_account.gke_nodes.email

    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]
  }

  logging_config {
    enable_components = [
      "SYSTEM_COMPONENTS",
      "WORKLOADS"
    ]
  }

  monitoring_config {
    enable_components = ["SYSTEM_COMPONENTS"]

    managed_prometheus {
      enabled = false
    }
  }

  resource_labels = {
    environment = "lab"
    application = "tomcat"
    managed-by  = "terraform"
  }

  depends_on = [
    google_project_iam_member.gke_node_permissions,
    google_artifact_registry_repository_iam_member.gke_reader,
    google_compute_router_nat.production
  ]
}

# Separately managed node pool
resource "google_container_node_pool" "tomcat" {
  name       = "tomcat-node-pool"
  project    = "tomcat-project-516306"
  location   = "asia-south1-a"
  cluster    = google_container_cluster.tomcat.name
  node_count = 2

  management {
    auto_repair  = true
    auto_upgrade = true
  }

  node_config {
    machine_type    = "e2-standard-2"
    disk_size_gb    = 30
    disk_type       = "pd-balanced"
    image_type      = "COS_CONTAINERD"
    service_account = google_service_account.gke_nodes.email

    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]

    workload_metadata_config {
      mode = "GKE_METADATA"
    }

    shielded_instance_config {
      enable_secure_boot          = true
      enable_integrity_monitoring = true
    }
  }
}

output "gke_cluster_name" {
  value = google_container_cluster.tomcat.name
}
