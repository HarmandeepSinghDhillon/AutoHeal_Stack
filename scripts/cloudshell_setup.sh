#!/bin/bash
# ==============================================================================
# AWS CloudShell Zero-Local Setup Script
# Installs Terraform, Ansible, and generates SSH Key in ~/bin
# ==============================================================================

set -e

echo "=== [1/4] Preparing AWS CloudShell Environment ==="
mkdir -p ~/bin
export PATH=$HOME/bin:$PATH
echo 'export PATH=$HOME/bin:$PATH' >> ~/.bashrc

echo "=== [2/4] Installing Terraform ==="
if ! command -v terraform &> /dev/null; then
    TERRAFORM_VERSION="1.8.2"
    wget -q https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}/terraform_${TERRAFORM_VERSION}_linux_amd64.zip -O /tmp/terraform.zip
    unzip -q -o /tmp/terraform.zip -d ~/bin/
    rm -f /tmp/terraform.zip
    chmod +x ~/bin/terraform
    echo "Terraform installed: $(terraform --version | head -n 1)"
else
    echo "Terraform already installed."
fi

echo "=== [3/4] Installing Ansible ==="
if ! command -v ansible &> /dev/null; then
    if command -v apt-get &> /dev/null; then
        sudo apt-get update -qq
        sudo apt-get install -y -qq ansible unzip curl
    else
        pip3 install --quiet --upgrade pip
        pip3 install --quiet ansible
    fi
    echo "Ansible installed: $(ansible --version | head -n 1)"
else
    echo "Ansible already installed."
fi

echo "=== [4/4] Creating EC2 SSH Key Pair in AWS ==="
KEY_NAME="devops-key"
KEY_FILE="$HOME/devops-key.pem"

if [ ! -f "$KEY_FILE" ]; then
    # Check if key exists in AWS
    KEY_EXISTS=$(aws ec2 describe-key-pairs --key-names "$KEY_NAME" 2>/dev/null || true)
    if [ -n "$KEY_EXISTS" ]; then
        echo "Key pair $KEY_NAME already exists in AWS. Deleting old key to create fresh pair..."
        aws ec2 delete-key-pair --key-name "$KEY_NAME"
    fi
    echo "Generating new AWS Key Pair: $KEY_NAME -> $KEY_FILE"
    aws ec2 create-key-pair --key-name "$KEY_NAME" --query 'KeyMaterial' --output text > "$KEY_FILE"
    chmod 400 "$KEY_FILE"
else
    echo "SSH key found at $KEY_FILE."
    chmod 400 "$KEY_FILE"
fi

echo "=========================================================="
echo " CloudShell setup complete! You are ready to deploy."
echo "=========================================================="
