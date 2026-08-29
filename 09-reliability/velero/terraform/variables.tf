variable "aws_region" {
  type    = string
  default = "ap-south-1"
}

variable "aws_profile" {
  type    = string
  default = "devops-platform"
}

variable "backup_bucket_name" {
  description = "Globally-unique S3 bucket name for Velero backups"
  type        = string
}
