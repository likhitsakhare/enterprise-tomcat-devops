# Enterprise Tomcat DevOps Project

## Overview

An end-to-end, production-style Java application infrastructure on Google Cloud Platform (GCP), designed around infrastructure automation, high availability, secure CI/CD, container orchestration and observability.

The project demonstrates the application lifecycle from source code and artifact generation to infrastructure provisioning, deployment, monitoring, scaling and disaster recovery.

## Application

An Employee Management System developed using Java, JSP, Apache Tomcat and MySQL.

### Application Features

- Employee CRUD operations
- Persistent MySQL database
- JNDI-based JDBC connection pooling
- Liveness and readiness health checks
- Nginx reverse proxy
- Maven-based WAR packaging

## Technology Stack

The project architecture uses the following technology stack, including components being integrated during development.

| Category | Technologies |
|---|---|
| Cloud Platform | Google Cloud Platform |
| Operating System | Ubuntu 22.04 LTS |
| Application Server | Apache Tomcat 10.1, OpenJDK 17 |
| Reverse Proxy | Nginx |
| Database | MySQL, Cloud SQL |
| Infrastructure as Code | Terraform |
| Automation | Bash Scripting |
| Version Control | Git, GitHub |
| Build Management | Maven |
| CI/CD | GitHub Actions |
| Artifact Management | Artifact Registry |
| High Availability | Managed Instance Groups, Application Load Balancer |
| Containerization | Docker |
| Container Orchestration | Kubernetes |
| GitOps | Helm, Argo CD |
| Observability | Prometheus, Grafana, Alertmanager |
| Logging | Google Cloud Logging |
| Security | IAM, IAP, Secret Manager, TLS |

## Architecture

The architecture is designed to support two deployment models:

### VM-Based Deployment

- Compute Engine instances running Apache Tomcat and Nginx
- Managed Instance Groups for autoscaling and autohealing
- Application Load Balancer with health-based traffic distribution
- Shared MySQL database with private connectivity

### Container-Based Deployment

- Dockerized Tomcat application
- Kubernetes Deployments, Services and Ingress
- Liveness and readiness probes
- Horizontal Pod Autoscaling
- Helm-based deployment configuration and Argo CD GitOps

## CI/CD Pipeline

The GitHub Actions pipeline automates Java application builds, WAR artifact validation, SHA-256 checksum generation and artifact uploading.

The deployment architecture incorporates versioned artifacts, security validation, rolling deployments, health checks and rollback mechanisms.

## Engineering Principles

- Infrastructure as Code
- Immutable and versioned artifacts
- Least-privilege access
- Automated and repeatable deployments
- High availability and fault tolerance
- Application and infrastructure observability
- Backup and disaster recovery
- Cloud cost optimization

## Author

**Likhit Sakhare**

Cloud & DevOps Engineer
