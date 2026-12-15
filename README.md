# 🛡️ AutoHeal Stack: Self-Healing Full-Stack Cloud Infrastructure on AWS Free Tier

> **Academic Course:** INT333 (DevOps) — Continuous Assessment 3 (CA3) Project  
> **Core Concepts:** Infrastructure-as-Code (Terraform), Configuration Management (Ansible & Puppet), Continuous Monitoring (Nagios Core), Chaos Engineering & Autonomous Drift Remediation.

---

## 🌟 Executive Summary
**AutoHeal Stack** is a production-grade, zero-local DevOps implementation engineered to provision, configure, monitor, and autonomously self-heal a full-stack web application running strictly inside the **AWS Free Tier** compute envelope.

The architecture decouples responsibilities across two Ubuntu 24.04 LTS EC2 instances:
1. **Node 1 (`control-monitor-node`):** Hosts the Puppet Server (Master) and Nagios Core 4 Monitoring System.
2. **Node 2 (`web-app-node`):** Hosts a lightweight Java 17 Spring Boot REST API, a React.js single-page dashboard served via Nginx reverse proxy, the Nagios NRPE telemetry daemon, and the Puppet Agent.

When human error, crash, or chaos tampering alters files or terminates services, **Puppet automatically remediates configuration drift** and restores service availability without manual engineer intervention.

---

## 🏗️ Architecture & Technology Matrix

| Layer / Tool | Primary Function | Host / Execution | Target & Ports |
| :--- | :--- | :--- | :--- |
| **Terraform** | Provisions VPC, Subnet, IGW, Route Tables, Security Group, and 2 EC2 instances; auto-renders `inventory.ini`. | AWS CloudShell | AWS EC2 / VPC APIs |
| **Ansible** | **Day-1 Push Setup:** Configures 2GB swap partition, installs Puppet Server & Nagios on Node 1; installs Java 17, Nginx, Puppet Agent & NRPE on Node 2. | AWS CloudShell | Node 1 & 2 (`SSH :22`) |
| **Puppet** | **Day-2 Pull Enforcement (every 30m):** Enforces state for Spring Boot service, React files, and Nginx reverse proxy. | Node 1 (Master) / Node 2 (Agent) | Node 2 (`Port :8140`) |
| **Nagios Core** | Continuous proactive telemetry: monitors `/api/health`, HTTP port 80, CPU load, disk usage, and JVM process. | Node 1 (Master) / Node 2 (NRPE) | Web UI (`:80/nagios`), NRPE (`:5666`) |
| **Spring Boot 3** | Java 17 REST API exposing `/api/health` and `/api/deployments` metadata. Memory-tuned (`-Xms128m -Xmx256m`). | Node 2 (App Node) | Systemd (`:8080`), Proxied by Nginx |
| **React.js + Vite** | Status & self-healing dashboard displaying live cluster status, component states, and chaos recovery prompts. | Node 2 (App Node) | Nginx Web Server (`:80`) |

---

## 🚀 Quick Start Guide (AWS CloudShell)

### Step 1: Clone Repository & Initialize Environment
Open **AWS CloudShell** from the AWS Management Console and execute:
```bash
git clone <YOUR_REPOSITORY_URL> AutoHeal_Stack
cd AutoHeal_Stack
chmod +x scripts/*.sh
./scripts/cloudshell_setup.sh
```

### Step 2: Deploy Complete Stack
Run the end-to-end automated deployment script:
```bash
./scripts/deploy.sh
```
This script runs Terraform to provision the cloud infrastructure, waits for instances to boot, and executes the Ansible bootstrap playbook.

### Step 3: Access Live Portals
- **React.js Application Dashboard:** `http://<web_app_public_ip>`
- **Spring Boot API Telemetry:** `http://<web_app_public_ip>/api/health`
- **Nagios Core Monitoring Web Portal:** `http://<control_monitor_public_ip>/nagios`
  - *Username:* `nagiosadmin`
  - *Password:* `Devops@12345`

### Step 4: Chaos Engineering Self-Healing Demo
Run the chaos demonstration script:
```bash
./scripts/chaos_test.sh
```
1. Simulates failure by killing Spring Boot and deleting web files on Node 2.
2. Shows that Nagios triggers a `CRITICAL` alert and React displays an offline warning banner.
3. Triggers Puppet convergence (`puppet agent -t`).
4. Verifies that Puppet autonomously recreates missing files and restarts the Spring Boot service, returning Nagios to `OK`.

---

## 📂 Project Directory Structure

```
AutoHeal_Stack/
├── backend/                       # Java 17 Spring Boot REST API
│   ├── pom.xml                    # Maven configuration
│   ├── src/main/java/com/cloudstack/api/
│   │   ├── CloudStackApplication.java
│   │   └── controller/StatusController.java
│   ├── src/main/resources/application.properties
│   └── systemd/springboot.service # Production systemd unit file
├── frontend/                      # React.js + Vite Single Page Application
│   ├── package.json
│   ├── vite.config.js
│   ├── index.html
│   └── src/
│       ├── main.jsx
│       ├── App.jsx                # Telemetry & Chaos Monitoring Dashboard
│       └── App.css                # Dark mode styling
├── terraform/                     # Infrastructure as Code
│   ├── main.tf                    # AWS VPC, Subnet, Security Group, EC2 & inventory generator
│   ├── variables.tf               # Region, instance type, key name definitions
│   ├── outputs.tf                 # Public IPs, connection strings, portal URLs
│   └── terraform.tfvars.example
├── ansible/                       # Day-1 Agentless Configuration Automation
│   ├── ansible.cfg                # Optimized SSH & sudo settings
│   ├── inventory.ini.example      # Sample inventory template
│   ├── bootstrap.yml              # Playbook for both cluster nodes
│   └── templates/
│       ├── nrpe.cfg.j2            # NRPE daemon config template
│       ├── puppet.conf.j2         # Puppet agent config template
│       └── nagios_host.cfg.j2     # Nagios host & service definition template
├── puppet/                        # Day-2 State Enforcement & Self-Healing
│   ├── manifests/
│   │   └── site.pp                # Autonomous desired-state enforcement manifest
│   └── files/
│       ├── nginx-default.conf     # Nginx reverse proxy configuration
│       └── springboot.service     # Systemd unit managed by Puppet
├── nagios/                        # Proactive Health Telemetry
│   ├── web-app-node.cfg           # Host and service checks configuration
│   └── nrpe-commands.cfg          # NRPE command definitions
├── scripts/                       # Orchestration and Evaluation Scripts
│   ├── cloudshell_setup.sh        # Installs Terraform, Ansible & SSH Key in CloudShell
│   ├── deploy.sh                  # One-click deploy script
│   ├── chaos_test.sh              # Live self-healing chaos test
│   └── verify.sh                  # Endpoint & health verification
├── docs/                          # Comprehensive Documentation
│   └── AWS_DEPLOYMENT_GUIDE.md    # Detailed AWS deployment manual
├── synopsis/                      # Academic Submission Materials
│   ├── AutoHeal_Stack_Synopsis_Handwritten.rtf  # Handwritten-styled Word Document (2-3 pages)
│   ├── AutoHeal_Stack_Synopsis.doc              # Word document format
│   ├── generate_synopsis_docx.py                # Python generator for .docx
│   └── SYNOPSIS.md                              # Markdown format of the synopsis
└── README.md                      # Project master documentation
```

---

## 💰 Free Tier Cost Safety Note
To ensure strictly **$0.00** charges:
- Both EC2 instances use `t3.micro` or `t2.micro` (eligible for the 750 free hours/month).
- Always stop instances when not testing:
  ```bash
  aws ec2 stop-instances --instance-ids <NODE1_ID> <NODE2_ID>
  ```
- When finished evaluating, tear down the environment:
  ```bash
  cd terraform && terraform destroy -auto-approve
  ```
