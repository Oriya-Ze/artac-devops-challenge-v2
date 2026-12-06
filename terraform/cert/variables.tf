variable "aws_region" {
  description = "AWS region; must match the ALB region in prod/"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Name of the project, used for tagging"
  type        = string
  default     = "sentiment-api"
}

variable "domain_name" {
  description = "Public domain name the API is served on"
  type        = string
  default     = "api.oriya.qzz.io"
}
