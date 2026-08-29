variable "aws_region" {
  type    = string
  default = "ap-south-1"
}

variable "aws_profile" {
  type    = string
  default = "devops-platform"
}

variable "my_ip_cidr" {
  description = "Your current public IP in /32 form"
  type        = string
}

variable "public_demo" {
  description = "true opens 80/443 to 0.0.0.0/0 (needed for real Let's Encrypt certs / public demos). false (default) keeps it to my_ip_cidr only. Read ../decision-mesh-and-tls.md before setting true."
  type        = bool
  default     = false
}
