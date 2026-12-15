#!/bin/bash
# ==============================================================================
# Full End-to-End Automated Deployment Script
# Runs Terraform apply -> Waits for SSH -> Runs Ansible Playbook
# ==============================================================================

set -e
export PATH="$HOME/bin:$PATH"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"

echo "=========================================================="
echo " Starting AutoHeal Stack Cloud Deployment"
echo " Course: INT333 DevOps CA3"
echo "=========================================================="

# 1. Terraform Phase
echo "--> [Step 1] Initializing and Applying Terraform Infrastructure..."
cd "$ROOT_DIR/terraform"

terraform init
terraform apply -auto-approve

echo "--> Terraform outputs captured:"
terraform output

# 2. Wait for Instances to be ready
echo "--> [Step 2] Waiting 45 seconds for EC2 instances to initialize SSH daemon..."
sleep 45

# 3. Ansible Phase
echo "--> [Step 3] Executing Ansible Bootstrap Playbook..."
cd "$ROOT_DIR/ansible"

if [ ! -f "inventory.ini" ]; then
    echo "ERROR: inventory.ini not found! Check Terraform local_file resource."
    exit 1
fi

echo "--> Testing Ansible ping connectivity..."
ansible -i inventory.ini all -m ping

echo "--> Running Full Bootstrap Playbook (Puppet + Nagios + App Stack)..."
ansible-playbook -i inventory.ini bootstrap.yml

echo "=========================================================="
echo " Deployment Successfully Completed!"
echo " React App Dashboard:    $(cd "$ROOT_DIR/terraform" && terraform output -raw react_dashboard_url)"
echo " Nagios Monitoring UI:   $(cd "$ROOT_DIR/terraform" && terraform output -raw nagios_dashboard_url)"
echo " API Health Check:       $(cd "$ROOT_DIR/terraform" && terraform output -raw spring_boot_health_url)"
echo "=========================================================="
