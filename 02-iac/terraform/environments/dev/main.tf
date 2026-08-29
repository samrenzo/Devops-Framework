# environments/dev/main.tf
#
# Root module for the "dev" environment. Uses the remote state backend created
# by ../../bootstrap. Fill in backend.tf and terraform.tfvars before running.

terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    # Values below are placeholders - real config goes in backend.hcl,
    # loaded via: terraform init -backend-config=backend.hcl
    # (kept separate so backend.hcl, which has no secrets but is
    # environment-specific, doesn't need editing this file directly)
  }
}

provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile
}

module "vpc" {
  source = "../../modules/vpc"

  vpc_cidr              = "10.20.0.0/16"
  azs                    = var.azs
  public_subnet_cidrs   = ["10.20.0.0/24", "10.20.1.0/24"]
  private_subnet_cidrs  = ["10.20.10.0/24", "10.20.11.0/24"]
  enable_nat_instance   = var.enable_nat_instance
  my_ip_cidr             = var.my_ip_cidr
  project_name           = "devops-platform"
  environment             = "dev"
}
