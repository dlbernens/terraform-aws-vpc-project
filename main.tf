# Create the VPC
resource "aws_vpc" "main_vpc" {
  cidr_block           = var.main_vpc_cidr
  enable_dns_support   = true # Enable DNS resolution for main_vpc thru AWS's resolver
  enable_dns_hostnames = true # Any EC2 instances added to the VPC will receive DNS hostnames

  tags = {
    Name = "main-vpc"
  }
}

# Create a subnet for the VPC
resource "aws_subnet" "main_vpc_subnet" {
  vpc_id = aws_vpc.main_vpc.id # main_vpc's ID

  cidr_block = cidrsubnet(var.main_vpc_cidr, 8, 1) # 10.0.1.0/24; Second subnet in the range

  tags = {
    Name = "main-vpc-subnet"
  }
}

# Create a route table for the VPC
resource "aws_route_table" "main_vpc_route_table" {
  vpc_id = aws_vpc.main_vpc.id

  tags = {
    Name = "main-vpc-route-table"
  }
}

# Connect the subnet to the route table
resource "aws_route_table_association" "main_vpc_route_table_association" {
  subnet_id      = aws_subnet.main_vpc_subnet.id
  route_table_id = aws_route_table.main_vpc_route_table.id
}

# Fetch latest Amazon Linux AMI to use for the VPC's EC2 instances
data "aws_ssm_parameter" "amazon_linux_2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

# Create multiple EC2 instances for the VPC, using for_each to iterate over a map
resource "aws_instance" "main_vpc_instances" {
  for_each = var.ec2_instances

  ami                         = data.aws_ssm_parameter.amazon_linux_2023.value
  instance_type               = each.value # All t2.micro
  subnet_id                   = aws_subnet.main_vpc_subnet.id
  associate_public_ip_address = false # Keep the instances private, at least for now

  tags = {
    Name = each.key
  }
}

# Create a security group for the VPC
resource "aws_security_group" "main_vpc_security_group" {
  name        = "main-vpc-sg"
  description = "Security group for the main VPC"
  vpc_id      = aws_vpc.main_vpc.id

  tags = {
    Name = "main-vpc-sg"
  }
}

# Create ingress rule for the VPC's security group: Allow all TCP from the VPC's own IP range
resource "aws_vpc_security_group_ingress_rule" "main_vpc_sg_inbound_rule" {
  security_group_id = aws_security_group.main_vpc_security_group.id

  cidr_ipv4   = aws_vpc.main_vpc.cidr_block
  ip_protocol = "tcp"
  from_port   = 0
  to_port     = 65535
  description = "Allow TCP from addresses within the VPC"
}

# Create egress rule for the VPC's security group: Allow all TCP to the VPC's own IP range
resource "aws_vpc_security_group_egress_rule" "main_vpc_sg_outbound_rule" {
  security_group_id = aws_security_group.main_vpc_security_group.id

  cidr_ipv4   = aws_vpc.main_vpc.cidr_block
  ip_protocol = "tcp"
  from_port   = 0
  to_port     = 65535
  description = "Allow TCP to all addresses within the VPC"
}