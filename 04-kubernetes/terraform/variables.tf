# terraform/variables.tf

variable "aws_region" {
  type    = string
  default = "ap-south-1"
}

variable "aws_profile" {
  type    = string
  default = "devops-platform"
}

variable "state_bucket_name" {
  description = "Same S3 bucket used in Phase 2 - to read the VPC remote state"
  type        = string
}

variable "my_ip_cidr" {
  description = "Your current public IP in /32 form"
  type        = string
}

variable "ssh_public_key_path" {
  description = "Path to your SSH public key, e.g. ~/.ssh/id_ed25519.pub"
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}
