#!/bin/bash
# ==============================================================================
# Stack Verification Script
# Validates both EC2 nodes, ports, health endpoints, and Nagios status
# ==============================================================================

set -e
export PATH="$HOME/bin:$PATH"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"

cd "$ROOT_DIR/terraform"

CONTROL_IP=$(terraform output -raw control_monitor_public_ip)
WEB_IP=$(terraform output -raw web_app_public_ip)

echo "=========================================================="
echo " 🔍 AUDITING AUTOHEAL DEVOPS INFRASTRUCTURE"
echo " Node 1 (Puppet & Nagios): $CONTROL_IP"
echo " Node 2 (React & Spring):  $WEB_IP"
echo "=========================================================="

echo "[1/4] Checking Node 2 HTTP Web Port (80)..."
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" "http://$WEB_IP/")
echo "      React UI response code: $HTTP_CODE"

echo "[2/4] Checking Node 2 Spring Boot Health API (/api/health)..."
API_RES=$(curl -s "http://$WEB_IP/api/health")
echo "      API Response: $API_RES"

echo "[3/4] Checking Node 1 Nagios Core Web Portal (80/nagios)..."
NAGIOS_CODE=$(curl -sL -o /dev/null -w "%{http_code}" -u nagiosadmin:Devops@12345 "http://$CONTROL_IP/nagios/")
echo "      Nagios Portal HTTP Code: $NAGIOS_CODE (200 = Success)"

echo "[4/4] Free Tier Memory Check on Node 2..."
ssh -o StrictHostKeyChecking=no -i "$HOME/devops-key.pem" "ubuntu@$WEB_IP" "free -h"

echo "=========================================================="
echo " Audit Complete!"
echo "=========================================================="
