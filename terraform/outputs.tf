output "control_monitor_public_ip" {
  description = "Public IPv4 address of Node 1 (Puppet Server & Nagios Core)"
  value       = aws_instance.control_monitor.public_ip
}

output "control_monitor_private_ip" {
  description = "Private IPv4 address of Node 1"
  value       = aws_instance.control_monitor.private_ip
}

output "web_app_public_ip" {
  description = "Public IPv4 address of Node 2 (React UI & Spring Boot API)"
  value       = aws_instance.web_app.public_ip
}

output "web_app_private_ip" {
  description = "Private IPv4 address of Node 2"
  value       = aws_instance.web_app.private_ip
}

output "react_dashboard_url" {
  description = "Public URL to access React.js Application"
  value       = "http://${aws_instance.web_app.public_ip}"
}

output "spring_boot_health_url" {
  description = "Public URL to verify Spring Boot REST API health"
  value       = "http://${aws_instance.web_app.public_ip}/api/health"
}

output "nagios_dashboard_url" {
  description = "Public URL to access Nagios Core Web UI (Credentials: nagiosadmin / Devops@12345)"
  value       = "http://${aws_instance.control_monitor.public_ip}/nagios"
}

output "ssh_command_node1" {
  description = "SSH Command to connect to Node 1"
  value       = "ssh -i ${var.ssh_private_key_path} ubuntu@${aws_instance.control_monitor.public_ip}"
}

output "ssh_command_node2" {
  description = "SSH Command to connect to Node 2"
  value       = "ssh -i ${var.ssh_private_key_path} ubuntu@${aws_instance.web_app.public_ip}"
}
