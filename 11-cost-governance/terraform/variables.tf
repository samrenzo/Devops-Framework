variable "aws_region" {
  type    = string
  default = "ap-south-1"
}

variable "aws_profile" {
  type    = string
  default = "devops-platform"
}

variable "cloudtrail_bucket_name" {
  description = "Globally-unique S3 bucket name for CloudTrail logs. MUST start with 'devops-platform-' to match the IAM policy's S3 resource pattern."
  type        = string
}

variable "alert_email" {
  description = "Email for budget notifications"
  type        = string
}
