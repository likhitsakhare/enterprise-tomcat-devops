# Enterprise Tomcat DevOps Project

## Overview

A production-inspired, end-to-end Java application infrastructure on Google Cloud Platform (GCP), designed around infrastructure automation, application availability, CI/CD, container orchestration, GitOps and observability.

The project demonstrates the complete application delivery lifecycle through two deployment architectures: traditional virtual machine-based deployment and modern containerized Kubernetes deployment.

## Application

An Employee Management System developed using Java, JSP, Apache Tomcat and MySQL.

### Application Features

- Employee CRUD operations
- Persistent MySQL database
- JNDI-based JDBC connection pooling
- Liveness and readiness health checks
- Maven-based WAR packaging
- JVM and Tomcat application metrics

## Technology Stack

| Category | Technologies |
|---|---|
| Cloud Platform | Google Cloud Platform |
| Operating System | Ubuntu 22.04 LTS, Container-Optimized OS |
| Application Server | Apache Tomcat 10.1, Java 17 |
| Reverse Proxy | Nginx |
| Database | MySQL, Google Cloud SQL |
| Infrastructure as Code | Terraform |
| Automation | Bash Scripting |
| Version Control | Git, GitHub |
| Build Management | Maven |
| CI/CD | GitHub Actions |
| Artifact Management | Google Artifact Registry |
| High Availability | Managed Instance Groups, Application Load Balancer |
| Containerization | Docker |
| Container Orchestration | Google Kubernetes Engine |
| Package Management | Helm |
| GitOps | Argo CD |
| Observability | Prometheus, Grafana, Alertmanager |
| Metrics Exporters | Node Exporter, JMX Exporter, Blackbox Exporter |
| Logging | Google Cloud Logging |
| Security Scanning | Trivy |
| Authentication | Workload Identity Federation, IAM, IAP |
| Secret Management | Google Secret Manager, Kubernetes Secrets |
| DNS Management | Google Cloud DNS |
| API Management | Google Cloud API Gateway, OpenAPI |

## Architecture

```mermaid
flowchart TD
    DEV[Developer] --> GH[GitHub Repository]
    GH --> CI[GitHub Actions]
    CI --> MAVEN[Maven Build]
    MAVEN --> WAR[WAR Artifact]
    MAVEN --> DOCKER[Docker Build]
    DOCKER --> SCAN[Trivy Scan]
    SCAN --> REG[Artifact Registry]

    subgraph GCP[Google Cloud Platform]
        subgraph VM[VM Deployment]
            LB[Application Load Balancer] --> MIG[Managed Instance Group]
            MIG --> VM1[Nginx and Tomcat VM 1]
            MIG --> VM2[Nginx and Tomcat VM 2]
        end

        subgraph GKE[Private GKE Cluster]
            ARGO[Argo CD] --> HELM[Helm]
            HELM --> SVC[ClusterIP Service]
            SVC --> POD1[Employee Pod 1]
            SVC --> POD2[Employee Pod 2]
            KPROM[GKE Prometheus]
            KALERT[GKE Alertmanager]
            POD1 -. Metrics .-> KPROM
            POD2 -. Metrics .-> KPROM
            KPROM --> KALERT
        end

        DB[(Private Cloud SQL MySQL)]
        VM1 --> DB
        VM2 --> DB
        POD1 --> DB
        POD2 --> DB

        subgraph MON[Monitoring VM]
            PROM[Prometheus]
            GRAF[Grafana]
            ALERT[Alertmanager]
            PROM --> GRAF
            PROM --> ALERT
        end

        VM1 -. Metrics .-> PROM
        VM2 -. Metrics .-> PROM
        KPROM -. Temporary Private Tunnel .-> GRAF
    end

    WAR --> REG
    GH --> ARGO
    REG --> MIG
    REG --> POD1
    REG --> POD2
    USER[Application Users] --> LB
    ADMIN[Administrator] -. Port Forward .-> SVC
    TF[Terraform] -. Provisions .-> GCP
```

## Infrastructure as Code

Google Cloud infrastructure is provisioned and managed using Terraform with a remote state backend.

- Custom VPC and private subnets
- Cloud Router and Cloud NAT
- Firewall rules and IAM service accounts
- Private Cloud SQL connectivity
- Secret Manager and Artifact Registry
- Compute Engine instance templates
- Managed Instance Groups and load balancing
- Dedicated monitoring VM
- Private GKE cluster

## Deployment Architectures

### VM-Based Deployment

- Compute Engine instances running Apache Tomcat and Nginx
- Managed Instance Groups for autoscaling and autohealing
- Application Load Balancer with health-based traffic distribution
- Automated instance bootstrapping
- Versioned WAR artifacts
- Shared MySQL database with private connectivity
- Infrastructure and application monitoring

### Container-Based Deployment

- Multi-stage Docker builds
- Non-root container execution
- Pinned Tomcat base image
- Container images stored in Artifact Registry
- Private GKE cluster
- Kubernetes Deployments and Services
- Liveness and readiness probes
- CPU and memory resource management
- Horizontal Pod Autoscaler configuration
- Pod Disruption Budget
- Rolling deployment strategy
- Helm-based application configuration
- Argo CD GitOps delivery

## CI/CD Pipeline

GitHub Actions automates application builds, artifact validation, container image creation and artifact publishing.

### WAR Pipeline

- Maven compilation and WAR packaging
- Application build validation
- SHA-256 checksum generation
- Versioned artifact publishing
- Deployment workflow

### Container Pipeline

- Multi-stage Docker image build
- Docker build caching
- Non-root runtime verification
- Trivy vulnerability reporting
- Keyless Google Cloud authentication using Workload Identity Federation
- Publishing uniquely tagged images to Artifact Registry

## GitOps with Argo CD

The Kubernetes application is managed through a declarative GitOps model.

```text
Source Code Change
        |
GitHub Actions
        |
Build and Scan Docker Image
        |
Publish to Artifact Registry
        |
Promote Image Tag in Helm Values
        |
Git Commit
        |
Argo CD Automatic Synchronization
        |
Kubernetes Rolling Deployment
        |
Application Health Validation
```

Git acts as the desired-state source for application deployment.

Argo CD manages application synchronization, drift reconciliation and application rollback through Git-based image promotion and revert operations.

## Monitoring and Observability

Prometheus, Grafana and Alertmanager provide visibility into both VM-based and Kubernetes-based workloads.

### Infrastructure Monitoring

- CPU, memory and disk utilization
- Instance availability
- Exporter availability
- Application endpoint availability
- Application response time

### Kubernetes Monitoring

- Node and pod resource utilization
- Desired and available replicas
- Container restarts
- Deployment availability
- Prometheus scrape target health

### JVM and Tomcat Monitoring

- JVM heap utilization
- JVM thread count
- Garbage collection
- Thread deadlock detection
- HTTP request throughput
- Request processing time
- Application error rate
- Tomcat thread pool utilization
- Active HTTP sessions

### Alerting

Prometheus alerting rules evaluate infrastructure availability, application health, JVM performance and Kubernetes deployment health.

Active alerts are forwarded to Alertmanager.

A central Grafana instance provides visibility across both monitoring environments through separate Prometheus data sources.

## DNS and API Management

### Cloud DNS

- Private DNS zone associated with the application VPC.
- Internal hostname resolution for Cloud SQL.
- Terraform-managed DNS records.
- Separation of internal name resolution from public application access.

### API Gateway

- OpenAPI-based API configuration.
- Versioned API configurations.
- Google-managed HTTPS API endpoint.
- Integration with the existing Application Load Balancer.
- Application liveness API routing.
- API request monitoring and logging through Google Cloud.

## Security Design

- Private networking and private database connectivity
- Cloud SQL TLS connectivity
- IAM-based service account access
- IAP-based administrative access
- Keyless CI/CD authentication
- Runtime secret management
- Non-root container execution
- Restricted Kubernetes security contexts
- Container vulnerability scanning
- Immutable container image tags

## Repository Structure

```text
enterprise-tomcat-devops/
├── .github/workflows/    # CI/CD pipelines
├── database/            # Database schema
├── docker/              # Container configuration
├── gitops/              # Argo CD configuration
├── helm/                # Kubernetes Helm chart
├── monitoring/          # Prometheus and Grafana configuration
├── scripts/             # Infrastructure and build automation
├── src/                 # Java application source code
├── terraform/           # Google Cloud infrastructure
├── api-gateway/         # OpenAPI configuration
├── Dockerfile
├── pom.xml
└── README.md
```

## Engineering Principles

- Infrastructure as Code
- Immutable and versioned artifacts
- Least-privilege access
- Automated and repeatable deployments
- Declarative infrastructure and application management
- Application availability and fault tolerance
- Infrastructure and application observability
- Backup and recovery planning
- Cloud cost optimization

## Project Scope

This project demonstrates practical implementation of cloud infrastructure, DevOps automation, CI/CD, container orchestration, GitOps and observability within a controlled, production-inspired lab environment.

## Author

**Likhit Sakhare**

Cloud & DevOps Engineer

GitHub: [likhitsakhare](https://github.com/likhitsakhare)
