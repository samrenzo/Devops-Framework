# modules/vpc/outputs.tf

output "vpc_id" {
  value = aws_vpc.main.id
}

output "public_subnet_ids" {
  value = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  value = aws_subnet.private[*].id
}

output "bastion_nat_sg_id" {
  value = aws_security_group.bastion_nat.id
}

output "private_app_sg_id" {
  value = aws_security_group.private_app.id
}

output "nat_instance_public_ip" {
  value       = var.enable_nat_instance ? aws_instance.nat[0].public_ip : null
  description = "Public IP of the NAT instance, if enabled"
}
