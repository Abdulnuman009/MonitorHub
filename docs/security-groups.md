# Security Group Architecture

To ensure the monitoring platform remains secure, access is strictly controlled using AWS Security Groups. The Application Load Balancer (ALB) acts as the single public entry point, while all backend instances communicate privately.

## 1. ALB Security Group (`alb-sg`)
Attached to the Application Load Balancer. Handles public web traffic.

| Direction | Port | Protocol | Source / Destination | Purpose |
| :--- | :--- | :--- | :--- | :--- |
| **Inbound** | 80 | TCP | `0.0.0.0/0` (Internet) | HTTP Web Access |
| **Outbound**| All | All | `monitoring-sg` | Route traffic to internal tools |

## 2. Monitoring Server Security Group (`monitoring-sg`)
Attached to the central EC2 instance running Prometheus, Grafana, and Alertmanager.

| Direction | Port | Protocol | Source / Destination | Purpose |
| :--- | :--- | :--- | :--- | :--- |
| **Inbound** | 3000 | TCP | `alb-sg` | Grafana UI access via ALB |
| **Inbound** | 9090 | TCP | `alb-sg` | Prometheus UI access via ALB |
| **Inbound** | 9093 | TCP | `alb-sg` | Alertmanager UI access via ALB |
| **Inbound** | 9100 | TCP | `monitoring-sg` | Prometheus scraping its own Node Exporter |
| **Outbound**| 9100 | TCP | `app-sg` | Prometheus scraping App Servers |

## 3. Application Server Security Group (`app-sg`)
Attached to the target EC2 instances being monitored.

| Direction | Port | Protocol | Source / Destination | Purpose |
| :--- | :--- | :--- | :--- | :--- |
| **Inbound** | 9100 | TCP | `monitoring-sg` | Allow Prometheus to scrape metrics |
| **Outbound**| 80/443| TCP | `0.0.0.0/0` | Internet access for updates/packages |