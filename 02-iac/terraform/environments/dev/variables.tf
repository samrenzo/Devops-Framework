# environments/dev/variables.tf

variable "aws_region" {
  type    = string
  default = "ap-south-1"
}

variable "aws_profile" {
  type    = string
  default = "devops-platform"
}

variable "azs" {
  description = "Availability zones - must have exactly 2, matching your region"
  type        = list(string)
}

variable "enable_nat_instance" {
  description = "Set true only while actively testing private-subnet egress. Remember to destroy/set false afterward - it's an EC2 instance running 24/7 otherwise."
  type        = bool
  default     = false
}

variable "my_ip_cidr" {
  description = "Your current public IP in /32 CIDR form. Find it with: curl -s ifconfig.me"
  type        = string
}
