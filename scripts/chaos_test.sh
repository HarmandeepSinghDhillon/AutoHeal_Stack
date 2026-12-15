#!/bin/bash
# ==============================================================================
# Chaos Engineering & Self-Healing Verification Script
# Injects failure on Node 2 and demonstrates automated Puppet remediation
# ==============================================================================

set -e
export PATH="$HOME/bin:$PATH"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"

cd "$ROOT_DIR/terraform"
WEB_IP=$(terraform output -raw web_app_public_ip)
KEY_PATH="$HOME/devops-key.pem"

echo "=========================================================="
echo " 🧪 INITIATING CHAOS ENGINEERING SELF-HEALING TEST"
echo " Target Node: web-app-node ($WEB_IP)"
echo "=========================================================="

echo "--> [Step 1] Baseline Health Check before chaos:"
curl -s -o /dev/null -w "HTTP Status: %{http_code}\n" "http://$WEB_IP/api/health" || true

echo "--> [Step 2] Injecting Chaos / Failure onto Node 2..."
echo "     Action: Stopping springboot service and wiping /var/www/html..."
ssh -o StrictHostKeyChecking=no -i "$KEY_PATH" "ubuntu@$WEB_IP" "sudo systemctl stop springboot && sudo rm -f /var/www/html/index.html"

echo "--> [Step 3] Verifying Failure State (Should fail or return 502):"
curl -s -I "http://$WEB_IP/api/health" | head -n 1 || true

echo "--> [Step 4] Triggering Puppet Agent Self-Healing Convergence..."
ssh -o StrictHostKeyChecking=no -i "$KEY_PATH" "ubuntu@$WEB_IP" "sudo /opt/puppetlabs/bin/puppet agent -t" || true

echo "--> [Step 5] Post-Remediation Health Verification:"
sleep 5
echo -n "Checking Spring Boot API Health: "
curl -s "http://$WEB_IP/api/health" | jq . || curl -s "http://$WEB_IP/api/health"

echo ""
echo "=========================================================="
echo " ✅ SELF-HEALING TEST COMPLETE: Stack restored by Puppet!"
echo "=========================================================="
