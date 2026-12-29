## VPC Outputs ##

# Output main_vpc's ID
output "main_vpc_id" {
  description = "The ID of the main VPC"
  value       = aws_vpc.main_vpc.id
}

# Output main_vpc's ARN
output "main_vpc_arn" {
  description = "ARN of the main VPC"
  value       = aws_vpc.main_vpc.arn
}

# Output main_vpc's instance tenancy setting (Dedicated hardware vs. shared w/ other customers)
output "main_vpc_instance_tenancy" {
  description = "Tenancy type for instances in the main VPC"
  value       = aws_vpc.main_vpc.instance_tenancy
}

## Subnet Outputs ##

# Output main_vpc_subnet's ARN
output "main_vpc_subnet_arn" {
  description = "ARN of the main subnet"
  value       = aws_subnet.main_vpc_subnet.arn
}

# Output main_vpc_subnet's CIDR block
output "main_vpc_subnet_cidr" {
  description = "CIDR block for main_vpc_subnet"
  value       = aws_subnet.main_vpc_subnet.cidr_block
}

## Route Table Outputs ##

# Output main_vpc_route_table's ID
output "main_vpc_route_table_id" {
  description = "ID of the main VPC route table"
  value       = aws_route_table.main_vpc_route_table.id
}

# Output main_vpc_route_table's ARN
output "main_vpc_route_table_arn" {
  description = "ARN of the main VPC route table"
  value       = aws_route_table.main_vpc_route_table.arn
}

# Output main_vpc_route_table's propagated routes from any Virtual Private Gateways
output "main_vpc_route_table_propagated_gateways" {
  description = "IDs of any Virtual Private Gateways whose routes were propagated to the main VPC route table"
  value       = aws_route_table.main_vpc_route_table.propagating_vgws
}

## EC2 Outputs ##

# Output the ARNs of all instances
output "main_vpc_instance_arns" {
  description = "ARNS of EC2 instances in the VPC"
  value = {
    for name, instance in aws_instance.main_vpc_instances :
    name => instance.arn
  }
}

# Output the security groups of all instances
output "main_vpc_instance_secgroups" {
  description = "Security group(s) for the EC2 instances in the VPC"
  value = {
    for name, instance in aws_instance.main_vpc_instances :
    name => instance.security_groups
  }
}