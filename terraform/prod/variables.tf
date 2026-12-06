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
  description = "EC2 instance type"
  type        = string
  default     = "t2.micro"
}

variable "app_port" {
  description = "Port the application listens on"
  type        = number
  default     = 8080
}

variable "docker_image" {
  description = "Docker image to deploy"
  type        = string
}

variable "github_oidc_repo" {
  description = "Repository part of the GitHub OIDC sub claim allowed to deploy. GitHub sends it as owner@owner_id/repo@repo_id (see CloudTrail AssumeRoleWithWebIdentity events)."
  type        = string
  default     = "Oriya-Ze@189972747/artac-devops-challenge-v2@1482755378"
}
