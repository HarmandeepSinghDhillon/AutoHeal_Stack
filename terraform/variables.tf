variable "aws_region" {
  description = "AWS deployment region"
  type        = string
  default     = "eu-north-1"
}

variable "instance_type" {
  description = "EC2 instance type (Free Tier eligible: t2.micro or t3.micro)"
  type        = string
  default     = "t3.micro"
}

variable "key_name" {
  description = "Name of the EC2 Key Pair to attach for SSH access"
  type        = string
  default     = "devops-key"
}

variable "project_name" {
  description = "Project identifier prefix for resource tagging"
  type        = string
  default     = "autoheal-stack"
}

variable "ssh_private_key_path" {
  description = "Local path to private SSH key used in generated inventory.ini"
  type        = string
  default     = "~/devops-key.pem"
}
