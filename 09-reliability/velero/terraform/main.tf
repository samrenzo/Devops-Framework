# terraform/main.tf
#
# Creates the S3 bucket Velero backs up into, and attaches S3 permissions
# scoped to that one bucket onto the EXISTING k3s node IAM role from Phase 4
# (referenced by name via a data source, not recreated). This means Velero
# authenticates via the node's instance-role credentials over IMDS - the
# same no-static-credentials pattern used for the ECR pull-secret refresh in
# Phase 5/6 - rather than a new access key stored as a Kubernetes Secret.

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

resource "aws_s3_bucket" "velero_backups" {
  bucket = var.backup_bucket_name

  tags = { Project = "devops-platform", Purpose = "velero-backups" }
}

resource "aws_s3_bucket_public_access_block" "velero_backups" {
  bucket                  = aws_s3_bucket.velero_backups.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "velero_backups" {
  bucket = aws_s3_bucket.velero_backups.id
  rule {
    id     = "expire-old-backups"
    status = "Enabled"
    expiration {
      days = 30   # keeps well within the free-tier 5GB S3 budget over time
    }
  }
}

# Reference the k3s node role created in Phase 4 - don't recreate it.
data "aws_iam_role" "k3s_node" {
  name = "devops-platform-k3s-node-role"
}

resource "aws_iam_role_policy" "velero_s3_access" {
  name = "velero-s3-access"
  role = data.aws_iam_role.k3s_node.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
        Resource = "${aws_s3_bucket.velero_backups.arn}/*"
      },
      {
        Effect   = "Allow"
        Action   = ["s3:ListBucket"]
        Resource = aws_s3_bucket.velero_backups.arn
      }
    ]
  })
}

output "backup_bucket" {
  value = aws_s3_bucket.velero_backups.bucket
}
