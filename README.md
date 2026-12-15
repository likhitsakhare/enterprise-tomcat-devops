# Enterprise Tomcat DevOps Project

A production-style Java application deployment on Google Cloud Platform, demonstrating infrastructure automation, CI/CD, application reliability, container orchestration and observability.

## Application

Employee Management System built using Java, Apache Tomcat, JSP and MySQL, supporting CRUD operations, JNDI connection pooling, liveness and readiness probes.

## Implementation Status

| Component | Status |
|---|---|
| Linux and Tomcat configuration | Completed |
| MySQL and JDBC integration | Completed |
| Nginx reverse proxy | Completed |
| WAR deployment | Completed |
| Backup and recovery baseline | Completed |
| GitHub Actions CI | In progress |
| Terraform infrastructure | Planned |
| GCP load balancing and MIG | Planned |
| Automated CI/CD deployment | Planned |
| Prometheus and Grafana | Planned |
| Docker and Kubernetes | Planned |
| Helm and Argo CD | Planned |
| Security and disaster recovery validation | Planned |

## Incident Simulations

- INC-001: Tomcat service outage — HTTP 502 Bad Gateway.
- INC-002: Corrupted WAR artifact — HTTP 404 Not Found.

Each incident demonstrates structured troubleshooting, log analysis, root cause identification, recovery and preventive measures.

## Project Objectives

- Infrastructure as Code using Terraform
- Highly available application architecture
- Secure and automated CI/CD pipelines
- Containerization and Kubernetes orchestration
- Monitoring, alerting and centralized logging
- Release management and rollback
- Backup, disaster recovery and incident management

## Environment

This is a production-style engineering lab using simulated workloads and dummy application data.

## Author

Likhit Sakhare
