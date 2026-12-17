variable "project_id" {
  description = "GCP project ID"
  type        = string
}

variable "region" {
  description = "GCP deployment region"
  type        = string
  default     = "asia-south1"
}

variable "vpc_name" {
  description = "Production VPC name"
  type        = string
  default     = "enterprise-tomcat-vpc"
}

variable "subnet_cidr" {
  description = "Production application subnet CIDR"
  type        = string
  default     = "10.10.10.0/24"
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "prod"
}

variable "allowed_client_cidr" {
  description = "Authorized client public IPv4 CIDR"
  type        = string
  sensitive   = true

  validation {
    condition = (
      can(cidrnetmask(var.allowed_client_cidr)) &&
      endswith(var.allowed_client_cidr, "/32")
    )
    error_message = "Provide a single public IPv4 address with /32."
  }
}

variable "enable_cloud_armor" {
  description = "Enable Cloud Armor when quota permits"
  type        = bool
  default     = false
}

variable "enable_public_frontend" {
  description = "Enable public load balancer frontend"
  type        = bool
  default     = false
}
