# terraform/main.tf
#
# Provisions a single t3.micro EC2 instance running k3s, in the public subnet
# from Phase 2's VPC (read via remote state - we don't recreate networking).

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

# ---- Read Phase 2's VPC state instead of recreating networking ----
data "terraform_remote_state" "vpc" {
  backend = "s3"
  config = {
    bucket = var.state_bucket_name
    key    = "dev/vpc/terraform.tfstate"
    region = var.aws_region
  }
}

# ---- IAM role: allows the node to pull from ECR without static credentials
#      baked into the instance. (Pods themselves still use a docker-registry
#      Secret since k3s has no IRSA - see decision doc - but giving the node
#      itself ECR read access keeps 'docker pull' / debugging on the box easy.) ----
resource "aws_iam_role" "k3s_node" {
  name = "devops-platform-k3s-node-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ecr_readonly" {
  role       = aws_iam_role.k3s_node.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}

resource "aws_iam_instance_profile" "k3s_node" {
  name = "devops-platform-k3s-node-profile"
  role = aws_iam_role.k3s_node.name
}

# ---- Security group: SSH + k3s API (6443) + app NodePort, all from my IP only ----
resource "aws_security_group" "k3s_node" {
  name        = "devops-platform-k3s-node-sg"
  description = "k3s single-node cluster - access restricted to my IP"
  vpc_id      = data.terraform_remote_state.vpc.outputs.vpc_id

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.my_ip_cidr]
  }

  ingress {
    description = "k3s / Kubernetes API"
    from_port   = 6443
    to_port     = 6443
    protocol    = "tcp"
    cidr_blocks = [var.my_ip_cidr]
  }

  ingress {
    description = "NodePort range for demoing apps"
    from_port   = 30000
    to_port     = 32767
    protocol    = "tcp"
    cidr_blocks = [var.my_ip_cidr]
  }

  egress {
    description = "All outbound (image pulls, package installs)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Project = "devops-platform", Name = "k3s-node-sg" }
}

# ---- SSH key pair (public key only - you generate the keypair locally) ----
resource "aws_key_pair" "k3s_node" {
  key_name   = "devops-platform-k3s-key"
  public_key = file(var.ssh_public_key_path)
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical
  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
}

resource "aws_instance" "k3s_node" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = "t3.micro" # free tier: 750 hrs/mo
  subnet_id                    = data.terraform_remote_state.vpc.outputs.public_subnet_ids[0]
  vpc_security_group_ids      = [aws_security_group.k3s_node.id]
  iam_instance_profile        = aws_iam_instance_profile.k3s_node.name
  key_name                     = aws_key_pair.k3s_node.key_name
  associate_public_ip_address = true

  root_block_device {
    volume_size = 20 # free tier: 30GB EBS/mo total, leaves headroom
    volume_type = "gp3"
  }

  # IMDSv2 hop limit: default is 1, which blocks the instance metadata service
  # from being reachable by processes running inside containers on this node
  # (their traffic takes an extra network hop). Raised to 2 here specifically
  # so the ECR-secret-refresh CronJob (Phase 5) can use the node's IAM role
  # via IMDS instead of static credentials baked into a pod.
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required" # IMDSv2 only, still secure
    http_put_response_hop_limit = 2
  }

  user_data = file("${path.module}/install-k3s.sh")

  tags = { Project = "devops-platform", Name = "devops-platform-k3s-node" }
}

output "k3s_node_public_ip" {
  value = aws_instance.k3s_node.public_ip
}
