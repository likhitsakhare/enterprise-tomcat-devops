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
