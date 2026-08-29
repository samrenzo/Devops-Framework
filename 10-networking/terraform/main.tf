# terraform/main.tf
#
# Adds port 80/443 ingress rules to the EXISTING k3s node Security Group
# (Phase 4, referenced via data source - not recreated). Scope is controlled
# by `public_demo`: false (default) keeps it to your IP only, true opens it
# to the internet for a real Let's Encrypt cert / live demo. See
# ../decision-mesh-and-tls.md before setting this to true.

terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  backend "s3" {
    # loaded via: terraform init -backend-config=backend.hcl
  }
}

provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile
}

data "aws_security_group" "k3s_node" {
  filter {
    name   = "group-name"
    values = ["devops-platform-k3s-node-sg"]
  }
}

locals {
  ingress_cidr = var.public_demo ? "0.0.0.0/0" : var.my_ip_cidr
}

resource "aws_security_group_rule" "ingress_http" {
  type              = "ingress"
  from_port         = 80
  to_port           = 80
  protocol          = "tcp"
  cidr_blocks       = [local.ingress_cidr]
  security_group_id = data.aws_security_group.k3s_node.id
  description       = "HTTP for Ingress controller (hostNetwork) - scope controlled by public_demo var"
}

resource "aws_security_group_rule" "ingress_https" {
  type              = "ingress"
  from_port         = 443
  to_port           = 443
  protocol          = "tcp"
  cidr_blocks       = [local.ingress_cidr]
  security_group_id = data.aws_security_group.k3s_node.id
  description       = "HTTPS for Ingress controller (hostNetwork) - scope controlled by public_demo var"
}

output "ingress_cidr_in_effect" {
  value       = local.ingress_cidr
  description = "Confirm this is what you expect before applying - 0.0.0.0/0 means genuinely public"
}
