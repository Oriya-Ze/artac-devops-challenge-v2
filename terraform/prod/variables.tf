variable "aws_region" {
  description = "AWS region to deploy to"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Name of the project, used for resource naming"
  type        = string
  default     = "sentiment-api"
}

variable "instance_type" {
  description = "EC2 instance type (x86_64)"
  type        = string
  default     = "t3a.micro"
}

variable "app_port" {
  description = "Port the application listens on"
  type        = number
  default     = 8080
}

variable "github_oidc_repo" {
  description = "Repository part of the GitHub OIDC sub claim allowed to deploy. GitHub sends it as owner@owner_id/repo@repo_id (see CloudTrail AssumeRoleWithWebIdentity events)."
  type        = string
  default     = "Oriya-Ze@189972747/artac-devops-challenge-v2@1482755378"
}

variable "domain_name" {
  description = "Public domain name the API is served on (certificate lives in terraform/cert)"
  type        = string
  default     = "api.oriya.qzz.io"
}

variable "availability_zones" {
  description = "Two AZs for the ALB and ASG (default VPC subnets)"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
}

variable "docker_image_repo" {
  description = "Container image repository (without tag); the tag comes from the SSM image_tag parameter"
  type        = string
  default     = "ghcr.io/oriya-ze/artac-devops-challenge-v2"
}

variable "alert_email" {
  description = "Email address that receives CloudWatch alarm notifications (set in terraform.tfvars)"
  type        = string

  validation {
    condition     = can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", var.alert_email))
    error_message = "alert_email must be a valid email address."
  }
}
