#!/bin/bash

# Verify all monitoring services are healthy and reachable.
# Run this on the monitoring server after full deployment.

set -e

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

pass() { echo -e "${GREEN}  ✓ $1${NC}"; }
fail() { echo -e "${RED}  ✗ $1${NC}"; }
info() { echo -e "${YELLOW}  → $1${NC}"; }

echo ""
echo "================================================"
echo " AWS Observability Platform — Health Check"
echo "================================================"
echo ""

# Prometheus
info "Checking Prometheus..."
if curl -sf http://localhost:9090/-/healthy > /dev/null; then
    pass "Prometheus is healthy (:9090)"
else
    fail "Prometheus is NOT healthy — run: sudo systemctl status prometheus"
fi

# Alertmanager
info "Checking Alertmanager..."
if curl -sf http://localhost:9093/-/healthy > /dev/null; then
    pass "Alertmanager is healthy (:9093)"
else
    fail "Alertmanager is NOT healthy — run: sudo systemctl status alertmanager"
fi

# Grafana
info "Checking Grafana..."
if curl -sf http://localhost:3000/api/health > /dev/null; then
    pass "Grafana is healthy (:3000)"
else
    fail "Grafana is NOT healthy — run: sudo systemctl status grafana-server"
fi

# Node Exporter (local)
info "Checking Node Exporter (local)..."
if curl -sf http://localhost:9100/metrics > /dev/null; then
    pass "Node Exporter is reachable (:9100)"
else
    fail "Node Exporter is NOT reachable — run: sudo systemctl status node_exporter"
fi

# Prometheus Targets
info "Checking Prometheus targets (scrape status)..."
UP_COUNT=$(curl -sf "http://localhost:9090/api/v1/targets" | python3 -c "
import sys, json
data = json.load(sys.stdin)
targets = data['data']['activeTargets']
up = [t for t in targets if t['health'] == 'up']
down = [t for t in targets if t['health'] != 'up']
print(f'{len(up)} up, {len(down)} down')
for t in down:
    print(f'  DOWN: {t[\"labels\"].get(\"instance\",\"unknown\")}')
" 2>/dev/null || echo "Could not query targets API")

echo "     Targets: $UP_COUNT"

# Systemd service statuses
echo ""
info "Systemd service statuses:"
for svc in prometheus alertmanager grafana-server node_exporter; do
    STATUS=$(systemctl is-active "$svc" 2>/dev/null || echo "not-found")
    if [ "$STATUS" = "active" ]; then
        pass "$svc: $STATUS"
    else
        fail "$svc: $STATUS"
    fi
done

echo ""
echo "================================================"
echo " Done. Fix any ✗ items before routing ALB traffic."
echo "================================================"
echo ""