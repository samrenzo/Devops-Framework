# bootstrap/main.tf
#
# Creates the S3 bucket + DynamoDB table used as the remote backend for every
# other Terraform config in this project. This config itself uses LOCAL state
# deliberately — it's the one exception to "always use remote state," because
# it's what creates the remote backend in the first place.
#
# Run this ONCE. After it succeeds, never destroy this bucket/table unless
# you're tearing down the entire project.

terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile
}

variable "aws_region" {
  description = "AWS region for all project resources"
  type        = string
  default     = "ap-south-1"
}

variable "aws_profile" {
  description = "AWS CLI profile (the least-privilege user from Phase 1)"
  type        = string
  default     = "devops-platform"
}

variable "state_bucket_name" {
  description = "Globally-unique S3 bucket name for Terraform state"
  type        = string
  # S3 bucket names are global across ALL AWS accounts, so this MUST be
  # overridden in terraform.tfvars with something unique to you.
}

resource "aws_s3_bucket" "tf_state" {
  bucket = var.state_bucket_name

  # Free tier: S3 gives 5GB free — Terraform state files are tiny (KBs), so
  # this costs effectively nothing even outside free tier.
  lifecycle {
    prevent_destroy = true
  }

  tags = {
    Project = "devops-platform"
    Purpose = "terraform-remote-state"
  }
}

resource "aws_s3_bucket_versioning" "tf_state" {
  bucket = aws_s3_bucket.tf_state.id
  versioning_configuration {
    status = "Enabled" # lets you recover a previous state file if something corrupts it
  }
}

resource "aws_s3_bucket_public_access_block" "tf_state" {
  bucket                  = aws_s3_bucket.tf_state.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "tf_state" {
  bucket = aws_s3_bucket.tf_state.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_dynamodb_table" "tf_lock" {
  name         = "devops-platform-tf-locks"
  billing_mode = "PAY_PER_REQUEST" # free tier: 25 RCU/WCU equivalent, this is nowhere near that
  hash_key     = "LockID"

  attribute {
    name = "LockID"
    type = "S"
  }

  tags = {
    Project = "devops-platform"
    Purpose = "terraform-state-locking"
  }
}

output "state_bucket" {
  value = aws_s3_bucket.tf_state.bucket
}

output "lock_table" {
  value = aws_dynamodb_table.tf_lock.name
}
