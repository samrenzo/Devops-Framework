# modules/vpc/variables.tf

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.20.0.0/16"
}

variable "azs" {
  description = "Availability zones to spread subnets across"
  type        = list(string)
}

variable "public_subnet_cidrs" {
  description = "CIDRs for public subnets, one per AZ"
  type        = list(string)
  default     = ["10.20.0.0/24", "10.20.1.0/24"]
}

variable "private_subnet_cidrs" {
  description = "CIDRs for private subnets, one per AZ"
  type        = list(string)
  default     = ["10.20.10.0/24", "10.20.11.0/24"]
}

variable "enable_nat_instance" {
  description = "Whether to create a free-tier t3.micro NAT instance for private subnet egress. Costs $0 in compute (free tier) but uses EC2 hours - remember to destroy when not in use."
  type        = bool
  default     = false
}

variable "my_ip_cidr" {
  description = "Your current public IP in CIDR form (e.g. 1.2.3.4/32), for SSH access rules. NEVER default this to 0.0.0.0/0."
  type        = string
}

variable "project_name" {
  description = "Prefix used for tagging/naming all resources"
  type        = string
  default     = "devops-platform"
}

variable "environment" {
  description = "Environment name (dev/staging/prod) - used in tags"
  type        = string
  default     = "dev"
}
