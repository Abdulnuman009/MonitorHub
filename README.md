# AWS Monitoring & Alerting Platform

![AWS](https://img.shields.io/badge/AWS-%23FF9900.svg?style=for-the-badge&logo=amazon-aws&logoColor=white)
![Prometheus](https://img.shields.io/badge/Prometheus-E6522C?style=for-the-badge&logo=Prometheus&logoColor=white)
![Grafana](https://img.shields.io/badge/grafana-%23F46800.svg?style=for-the-badge&logo=grafana&logoColor=white)
![Alertmanager](https://img.shields.io/badge/Alertmanager-E6522C?style=for-the-badge&logo=Prometheus&logoColor=white)
![PagerDuty](https://img.shields.io/badge/PagerDuty-06A730?style=for-the-badge&logo=pagerduty&logoColor=white)

A production-inspired infrastructure monitoring platform built on AWS using Prometheus, Grafana, Alertmanager, and Node Exporter. Centralized infrastructure monitoring with automated metrics collection, time-series storage, visualization dashboards, and incident routing — covering multiple Linux servers behind a private network boundary.

---

## Platform Overview

This project addresses distributed system monitoring by deploying a centralized metrics pipeline inside a private AWS VPC. Node Exporters on each EC2 instance continuously expose hardware and OS metrics. Prometheus scrapes those endpoints every 15 seconds, evaluates PromQL-based alert rules, and fires critical alerts to Alertmanager, which deduplicates and routes them to PagerDuty for on-call incident management. Grafana connects directly to Prometheus for live dashboards.

All monitoring tools run on a single private EC2 instance. Public access is gated through an Application Load Balancer with dedicated Target Groups per service — no monitoring port is exposed to the internet directly.

---

## Architecture

![Architecture Diagram](./architecture/architecture.png)

---

## Technology Stack

| Layer | Technology |
|---|---|
| Cloud Infrastructure | AWS VPC, EC2, Application Load Balancer, Security Groups, NAT Gateway |
| Metrics Collection | Prometheus Node Exporter v1.9.1 |
| Metrics Storage | Prometheus v3.5.0 (TSDB) |
| Visualization | Grafana Enterprise v13.0.2 |
| Alerting | Prometheus Alertmanager v0.27.0 |
| Incident Management | PagerDuty (Events API v2) |
| Service Management | Linux systemd |

---

## Repository Structure

```
AWS-Monitoring-Platform/
│
├── README.md
│
├── scripts/
│   ├── node-exporter.sh          # Node Exporter install + systemd setup
│   ├── prometheus.sh             # Prometheus install + config generation
│   ├── grafana.sh                # Grafana Enterprise install
│   ├── verify.sh                 # Verify all monitoring services are healthy
│   └── alertmanager.sh           # Alertmanager install + systemd setup
│
├── prometheus/
│   ├── prometheus.yaml           # Scrape config + alerting targets
│   └── alert-rules.yaml          # PromQL alert rules
│
├── alertmanager/
│   └── alertmanager.yaml         # Routing tree + PagerDuty receiver
│
├── grafana/
│   └── provisioning/
│       └── datasources.yaml      # Auto-provision Prometheus datasource
│
├── architecture/
│   └── architecture.png
│
└── screenshots/
    ├── prometheus-targets.png 
    └── grafana-dashboard.png
```

---

## Metrics Pipeline

1. **Collection** — Node Exporter runs as a `systemd` service on every EC2 instance (monitoring server + all app servers), exposing ~1000 host metrics at `:9100/metrics`.
2. **Scraping** — Prometheus polls each `9100` endpoint every 15 seconds and stores readings in its local TSDB.
3. **Evaluation** — Prometheus continuously evaluates the PromQL rules defined in `alert-rules.yaml`. A rule must remain in breach for its `for` duration before firing.
4. **Routing** — Fired alerts are forwarded to Alertmanager at `localhost:9093`. Alertmanager groups related alerts, waits 10 seconds for additional signals, then sends a single deduplicated payload to PagerDuty.
5. **Incident** — PagerDuty pages the on-call engineer and tracks acknowledgement and resolution.

---

## Alert Rules

| Alert | Condition | Duration | Severity |
|---|---|---|---|
| `NodeDown` | `up == 0` | 1 min | critical |
| `HighCPUUsage` | CPU utilization > 80% | 5 min | warning |
| `HighMemoryUsage` | Memory utilization > 85% | 5 min | warning |
| `HighDiskUsage` | Root disk usage > 80% | 5 min | warning |

---

## ALB Target Group Health Checks

Each monitoring tool has its own Target Group with a dedicated health check path — traffic is only forwarded to a healthy instance.

| Service | Port | Health Check Path |
|---|---|---|
| Grafana | 3000 | `/api/health` |
| Prometheus | 9090 | `/-/healthy` |
| Alertmanager | 9093 | `/-/healthy` |

---

## Sample PromQL Queries

**CPU utilization across all instances**
```promql
100 - (avg by(instance)(rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100)
```

**Memory utilization**
```promql
(1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) * 100
```

**Root disk utilization**
```promql
(1 - (node_filesystem_avail_bytes{mountpoint="/",fstype!~"tmpfs|overlay"} / node_filesystem_size_bytes{mountpoint="/",fstype!~"tmpfs|overlay"})) * 100
```

**Server uptime**
```promql
node_time_seconds - node_boot_time_seconds
```

**Network receive rate (bytes/sec)**
```promql
rate(node_network_receive_bytes_total{device!="lo"}[5m])
```

---

## Grafana Dashboards

| Dashboard | ID | Purpose |
|---|---|---|
| Node Exporter Full | 1860 | CPU, memory, disk I/O, network per instance |
| Prometheus Stats | 3662 | Scrape durations, TSDB health, WAL size |

---

## Deployment Guide

### Prerequisites

- AWS account with an existing VPC, two private subnets, and one public subnet
- Three EC2 instances (Ubuntu 22.04 LTS recommended) — one monitoring server, two app servers
- Security groups configured per the architecture above
- ALB created with three Target Groups (Grafana :3000, Prometheus :9090, Alertmanager :9093)
- PagerDuty integration key (Events API v2)

### Step 1 — Install Node Exporter on all three servers

Run on **each** EC2 instance (monitoring server + both app servers):

```bash
chmod +x scripts/node-exporter.sh
sudo bash scripts/node-exporter.sh
```

Verify the endpoint is reachable:

```bash
curl http://localhost:9100/metrics | head -5
```

### Step 2 — Install Prometheus on the monitoring server

Open `scripts/prometheus.sh` and update the private IP addresses at the top:

```bash
MONITORING_SERVER="<monitoring-server-private-ip>:9100"
APP_SERVER_1="<app-server-1-private-ip>:9100"
APP_SERVER_2="<app-server-2-private-ip>:9100"
```

Then run:

```bash
chmod +x scripts/prometheus.sh
sudo bash scripts/prometheus.sh
```

Copy the alert rules into place:

```bash
sudo cp prometheus/alert-rules.yaml /etc/prometheus/alert-rules.yaml
sudo chown prometheus:prometheus /etc/prometheus/alert-rules.yaml
```

Add the `rule_files` block to `/etc/prometheus/prometheus.yaml` if not already present:

```yaml
rule_files:
  - "alert-rules.yaml"
```

Reload Prometheus:

```bash
sudo systemctl restart prometheus
```

Verify targets at `http://<monitoring-server-ip>:9090/targets` — all instances should show **UP**.

### Step 3 — Install Grafana on the monitoring server

```bash
chmod +x scripts/grafana.sh
sudo bash scripts/grafana.sh
```

Access Grafana at `http://localhost:3000` (default credentials: `admin` / `admin`). On first login you will be prompted to set a new password.

Add Prometheus as a data source:

- Navigate to **Connections → Data sources → Add data source**
- Select **Prometheus**
- URL: `http://localhost:9090`
- Click **Save & test**

Import the Node Exporter Full dashboard:

- Navigate to **Dashboards → Import**
- Enter dashboard ID `1860` → Load → Select Prometheus data source → Import

### Step 4 — Install Alertmanager on the monitoring server

```bash
chmod +x scripts/alertmanager.sh
sudo bash scripts/alertmanager.sh
```

Copy and configure the Alertmanager config:

```bash
sudo cp alertmanager/alertmanager.yaml /etc/alertmanager/alertmanager.yaml
```

Edit `/etc/alertmanager/alertmanager.yaml` and replace `<YOUR_PAGERDUTY_INTEGRATION_KEY>` with your actual PagerDuty routing key.

```bash
sudo chown alertmanager:alertmanager /etc/alertmanager/alertmanager.yaml
sudo systemctl restart alertmanager
sudo systemctl status alertmanager
```

Add the Alertmanager target to `/etc/prometheus/prometheus.yaml`:

```yaml
alerting:
  alertmanagers:
    - static_configs:
        - targets:
            - "localhost:9093"
```

Reload Prometheus:

```bash
sudo systemctl restart prometheus
```

### Step 5 — Register instances with ALB Target Groups

In the AWS Console (or CLI), register the monitoring EC2 instance with all three Target Groups on ports 3000, 9090, and 9093. Confirm health checks pass before routing traffic.

### Step 6 — Verify end-to-end

| Check | Expected Result |
|---|---|
| `curl http://localhost:9090/-/healthy` | `Prometheus Server is Healthy.` |
| `curl http://localhost:9093/-/healthy` | `OK` |
| `curl http://localhost:3000/api/health` | `{"database":"ok","version":"...",...}` |
| Prometheus Targets page | All instances **UP** |
| Grafana dashboard 1860 | Live CPU / memory / disk panels |
| Trigger `NodeDown` (stop Node Exporter on one server) | Alert fires in Prometheus → Alertmanager → PagerDuty |

---

## Roadmap

- [ ] Terraform automation (full IaC)
- [ ] Route53 custom domain
- [ ] HTTPS via AWS Certificate Manager (ACM)
- [ ] Slack notification receiver in Alertmanager
- [ ] CloudWatch Logs datasource in Grafana
- [ ] Loki for centralized log aggregation
- [ ] Application-level custom metrics (business KPIs via Pushgateway)
- [ ] Multi-AZ monitoring redundancy

---

## Author

**Mohammed Abdul Numan**  
Full Stack & Cloud Engineer — building hands-on AWS Monitoring systems.
