# AWS Deployment & Implementation Guide: AutoHeal Stack
## Self-Healing Full-Stack Cloud Infrastructure on AWS Free Tier
**Course:** INT333 DevOps Continuous Assessment 3 (CA3)  
**Architecture:** Zero-Local (100% executed in AWS CloudShell)  
**Target:** Ubuntu 24.04 LTS on AWS Free Tier (`t2.micro` / `t3.micro`)

---

## 1. Architectural Philosophy: The Zero-Local Model
In production and academic DevOps evaluation, local laptop setups suffer from drift, missing drivers, OS incompatibilities (Windows vs Linux vs macOS), and firewall hurdles.  
This project employs a **Zero-Local Architecture**:
- All orchestration commands (Terraform, Ansible, SSH) execute directly from **AWS CloudShell**—a free, browser-based, pre-authenticated Linux terminal provided by AWS.
- Nothing is installed on your personal PC.
- State is preserved inside AWS CloudShell's persistent storage.

```
       +-------------------------------------------------------------+
       |               AWS CloudShell (Browser Terminal)             |
       |  - Terraform 1.8.x    - Ansible Core    - SSH Key Storage   |
       +------------------------------+------------------------------+
                                      |
                    +-----------------+-----------------+
                    |                                   |
         (Day-1 Push via SSH :22)            (Day-1 Push via SSH :22)
                    v                                   v
+------------------------------------+   +------------------------------------+
|  Node 1: control-monitor-node      |   |  Node 2: web-app-node              |
|  - IP: Public + Private 10.0.1.x   |   |  - IP: Public + Private 10.0.1.y   |
|  - Puppet Server 8 (Port 8140)     |<--|  - Puppet Agent (pulls every 30m)  |
|  - Nagios Core 4 + Apache (Port 80)|-->|  - NRPE Daemon (Port 5666)        |
|  - 2GB Swap (Memory Tuned: 512MB)  |   |  - Java 17 + Spring Boot (:8080)   |
|                                    |   |  - Nginx Reverse Proxy (:80)       |
|                                    |   |  - React.js Frontend (/var/www)    |
+------------------------------------+   +------------------------------------+
```

---

## 2. AWS Free Tier Cost Control & Safeguards
> [!IMPORTANT]
> **Free Tier Rules:** AWS provides 750 combined hours/month of `t2.micro` or `t3.micro`.  
> Since this architecture deploys **two** instances running in parallel:
> 1. Running 2 instances consumes 2 hours per clock hour (~375 hours max per month).
> 2. **Always stop both instances when not actively testing or presenting**:
>    ```bash
>    aws ec2 stop-instances --instance-ids <Node1_ID> <Node2_ID>
>    ```
> 3. To set a $1.00 budget alert: AWS Console -> Billing -> Budgets -> Create Budget -> Zero-spend / $1 budget alert.

---

## 3. Step-by-Step Implementation Walkthrough

### Phase 1: Launch CloudShell & Initialize Environment
1. Log in to the [AWS Management Console](https://console.aws.amazon.com/).
2. Select your preferred region (e.g., `us-east-1` N. Virginia or `us-east-2` Ohio).
3. Click the **CloudShell** icon (>_) in the top navigation bar.
4. Clone or copy your `AutoHeal_Stack` project folder into CloudShell:
   ```bash
   git clone <YOUR_REPO_URL> AutoHeal_Stack
   cd AutoHeal_Stack
   ```
5. Run the CloudShell bootstrap script to automatically install Terraform, Ansible, and generate an SSH Key Pair:
   ```bash
   chmod +x scripts/*.sh
   ./scripts/cloudshell_setup.sh
   ```

---

### Phase 2: Provision Infrastructure with Terraform
1. Navigate to the terraform directory:
   ```bash
   cd terraform
   terraform init
   ```
2. Review the infrastructure plan:
   ```bash
   terraform plan
   ```
   *Resources provisioned:*
   - 1 Custom VPC (`10.0.0.0/16`)
   - 1 Public Subnet (`10.0.1.0/24`) with Internet Gateway & Route Table
   - 1 Multi-port Security Group (allowing 22, 80, 8080, 8140, 5666, ICMP)
   - 2 Ubuntu 24.04 LTS EC2 instances (`control-monitor-node` & `web-app-node`)
   - 1 Auto-generated `ansible/inventory.ini` containing exact public and private IPs

3. Apply the infrastructure:
   ```bash
   terraform apply -auto-approve
   ```
   *Execution takes ~45-60 seconds. Note down the public IPs displayed in the terminal output.*

---

### Phase 3: Bootstrap Stack with Ansible
Ansible performs the agentless Day-1 installation across both nodes:
1. Verify connectivity:
   ```bash
   cd ../ansible
   ansible -i inventory.ini all -m ping
   ```
2. Execute the bootstrap playbook:
   ```bash
   ansible-playbook -i inventory.ini bootstrap.yml
   ```
   *What Ansible executes automatically:*
   - **Node 1 & Node 2:** Configures a 2GB swap partition to prevent out-of-memory errors on 1GB RAM instances.
   - **Node 1:** Installs Puppet Server 8 (memory-capped to 512MB), Apache2, PHP, and Nagios Core 4.
   - **Node 1:** Deploys Puppet manifests (`site.pp`), sets `nagiosadmin` credentials, and configures Nagios host definitions.
   - **Node 2:** Installs OpenJDK 17, Nginx, Nagios NRPE agent, and Puppet Agent 8.
   - **Node 2:** Deploys Spring Boot systemd service and React static web build.
   - **Node 2:** Runs initial Puppet convergence (`puppet agent -t`) to bind the node to the master.

---

### Phase 4: Puppet Day-2 Continuous State Enforcement
Puppet runs as an autonomous agent on Node 2, checking in with Node 1 every 30 minutes to pull the desired state defined in `/etc/puppetlabs/code/environments/production/manifests/site.pp`.
- **Enforced Resources:**
  1. `/var/www/html/index.html` (React build files)
  2. `/opt/app/app.jar` (Backend Spring Boot executable)
  3. `/etc/nginx/sites-available/default` (Reverse proxy routing `/api/` to port 8080)
  4. Systemd unit `springboot.service` (`ensure => running, enable => true`)
  5. Systemd service `nginx` (`ensure => running, enable => true`)

To run Puppet on-demand on Node 2:
```bash
ssh -i ~/devops-key.pem ubuntu@<WEB_APP_PUBLIC_IP>
sudo /opt/puppetlabs/bin/puppet agent -t
```

---

### Phase 5: Monitoring Verification with Nagios Core
1. Open a browser and visit:
   ```
   http://<CONTROL_MONITOR_PUBLIC_IP>/nagios
   ```
2. Log in with the credentials:
   - **Username:** `nagiosadmin`
   - **Password:** `Devops@12345`
3. Click **Hosts** and **Services** on the left menu:
   - **PING Connectivity:** OK
   - **Frontend - Nginx Web UI (Port 80):** HTTP OK
   - **Backend - Spring Boot /api/health:** HTTP OK (status: "UP")
   - **Telemetry - CPU Load:** OK
   - **Telemetry - Root Disk Space:** OK
   - **Process - Spring Boot JVM Service:** OK (1 process running)
   - **Process - Puppet Agent Daemon:** OK (1 process running)

---

### Phase 6: Application Dashboard Verification
1. Open a browser and visit:
   ```
   http://<WEB_APP_PUBLIC_IP>
   ```
2. You will see the **Cloud Infrastructure & App Monitor** dashboard:
   - Shows live cluster status: `UP`
   - Live polling every 10 seconds with hostname and timestamp
   - Table of Puppet & Ansible enforced components
   - Interactive form to register a new managed service

---

## 4. Live Chaos Engineering & Self-Healing Demonstration
This is the core evaluation scenario:

### Step 1: Inject Failure (Drift Simulation)
SSH into Node 2 and simulate an accidental service crash and file deletion:
```bash
ssh -i ~/devops-key.pem ubuntu@<WEB_APP_PUBLIC_IP>

# Intentionally terminate Spring Boot and destroy frontend files
sudo systemctl stop springboot
sudo rm -f /var/www/html/index.html
```

### Step 2: Observe Failure Detection
- Refresh the React Dashboard: An alert banner will display:  
  `CRITICAL FAILURE DETECTED: Spring Boot API offline — awaiting Puppet self-healing...`
- Check Nagios (`/nagios`): The service `Backend - Spring Boot /api/health` turns **CRITICAL** (Red).

### Step 3: Observe Autonomous Self-Healing
Trigger Puppet agent convergence (or wait for the 30-minute pull cycle):
```bash
sudo /opt/puppetlabs/bin/puppet agent -t
```
*Puppet output:*
- Notice Puppet detects that `/var/www/html/index.html` was missing -> Restores it immediately.
- Notice Puppet detects that `springboot.service` was stopped -> Issues `systemctl start springboot`.
- Exit the SSH session.

### Step 4: Post-Healing Verification
- Refresh the React Dashboard: Returns to green `UP` status.
- Refresh Nagios: Returns to green `OK` status across all checks.

---

## 5. Teardown / Resource Destruction (Zero Cost)
When your assessment presentation is complete, destroy all cloud resources with one command in CloudShell:
```bash
cd ~/AutoHeal_Stack/terraform
terraform destroy -auto-approve
```
This terminates both EC2 instances, the VPC, subnets, and security groups, ensuring **$0.00** extra spend.
