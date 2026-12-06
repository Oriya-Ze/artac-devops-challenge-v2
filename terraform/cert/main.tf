# ACM certificate for the public API domain.
#
# Kept in its own root, separate from prod/, so the certificate (and its manual
# DNS validation at the external DNS provider) survives prod destroy/recreate.
# prod/ only looks it up with a data source.

terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    bucket       = "artac-tfstate-376129883917"
    key          = "cert/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  region = var.aws_region
}

resource "aws_acm_certificate" "app" {
  domain_name       = var.domain_name
  validation_method = "DNS"

  tags = {
    Project = var.project_name
  }

  lifecycle {
    create_before_destroy = true
  }
}
