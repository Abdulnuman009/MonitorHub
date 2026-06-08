# AWS Observability Platform

A production-inspired observability and monitoring platform built on AWS using Prometheus, Node Exporter, Application Load Balancer (ALB), and EC2 instances.

This project demonstrates how to build a centralized monitoring solution capable of collecting, storing, querying, and alerting on infrastructure metrics across multiple Linux servers.

---

## Project Goals

The objective of this project is to gain hands-on experience with:

* AWS networking fundamentals
* Private and public subnet architecture
* Security Group design
* EC2 monitoring
* Prometheus architecture
* Node Exporter metrics collection
* Alerting and incident management
* Production-grade monitoring practices

---

## Architecture

```text
                           Internet
                               |
                               ▼

                 Application Load Balancer
                               |
                               ▼

                    Monitoring EC2 Server
          ┌─────────────────────────────────────┐
          │                                     │
          │  Prometheus                         │
          │  Node Exporter                      │
          │                                     │
          └─────────────────────────────────────┘
                     ▲                 ▲
                     │                 │
                     │                 │

          ┌─────────────────┐ ┌─────────────────┐
          │   App Server 1  │ │   App Server 2  │
          │                 │ │                 │
          │ Node Exporter   │ │ Node Exporter   │
          └─────────────────┘ └─────────────────┘
```

---

## Current Features

### Infrastructure Monitoring

* Multi-server monitoring
* Centralized metrics collection
* Prometheus TSDB storage
* Linux system metrics
* EC2 instance monitoring

### Node Exporter Metrics

Collected metrics include:

* CPU Utilization
* Memory Usage
* Disk Usage
* Filesystem Statistics
* System Load
* Uptime
* Network Traffic
* Process Information

### Prometheus Monitoring

* Metrics scraping
* Time-series storage
* PromQL queries
* Alert rule evaluation
* Multi-target monitoring

### AWS Components

* VPC
* Public and Private Subnets
* Security Groups
* Application Load Balancer
* EC2 Instances

---

## Repository Structure

```text
AWS-Observability-Platform/
│
├── README.md
│
├── scripts/
│   ├── install-node-exporter.sh
│   └── install-prometheus.sh
│
├── prometheus/
│   ├── prometheus.yaml
│   └── alert-rules.yaml
│
├── screenshots/
│
└── architecture/
```

---

## Monitoring Targets

The monitoring server currently scrapes metrics from:

| Server         | Purpose                    |
| -------------- | -------------------------- |
| Monitoring EC2 | Prometheus + Node Exporter |
| App Server 1   | Node Exporter              |
| App Server 2   | Node Exporter              |

---

## Prometheus Alert Rules

Current alert rules include:

### Node Down

Triggers when a monitored target becomes unreachable.

### High CPU Usage

Triggers when CPU utilization remains above the configured threshold.

### High Memory Usage

Triggers when memory utilization exceeds the configured threshold.

---

## Installation

### Install Node Exporter

```bash
chmod +x scripts/install-node-exporter.sh
sudo ./scripts/install-node-exporter.sh
```

### Install Prometheus

Update target IP addresses inside:

```text
prometheus/prometheus.yaml
```

Then run:

```bash
chmod +x scripts/install-prometheus.sh
sudo ./scripts/install-prometheus.sh
```

---

## Sample PromQL Queries

### CPU Utilization

```promql
100 - (avg by(instance)(rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100)
```

### Memory Utilization

```promql
(1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) * 100
```

### Disk Utilization

```promql
(1 - (node_filesystem_avail_bytes{mountpoint="/"} / node_filesystem_size_bytes{mountpoint="/"})) * 100
```

### Server Uptime

```promql
node_time_seconds - node_boot_time_seconds
```

---

## Security Considerations

This project follows several production-oriented practices:

* Monitoring servers deployed in private subnets
* Node Exporter not exposed publicly
* Security Groups restricted to required ports
* ALB used as controlled entry point
* Principle of least privilege

---

## Roadmap

Planned enhancements:

* Grafana dashboards
* Alertmanager integration
* PagerDuty integration
* CloudWatch datasource integration
* Route53 custom domain
* HTTPS using ACM certificates
* Slack notifications
* Infrastructure diagrams
* Terraform automation

---

## Learning Outcomes

This project provides hands-on experience with:

* Observability fundamentals
* Infrastructure monitoring
* Time-series databases
* Prometheus architecture
* AWS networking
* Security Groups
* Load Balancers
* Monitoring and alerting workflows
* Production troubleshooting

---

## Author

Mohammed Abdul Numan

Built as part of a hands-on AWS observability learning project focused on understanding how modern monitoring and alerting systems are implemented in production environments.