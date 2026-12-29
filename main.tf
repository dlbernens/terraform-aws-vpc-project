# Create the VPC
resource "aws_vpc" "main_vpc" {
  cidr_block = var.main_vpc_cidr
  enable_dns_support = true # Enable DNS resolution for main_vpc thru AWS's resolver
  enable_dns_hostnames = true # Any EC2 instances added to the VPC will receive DNS hostnames

  tags = {
    Name = "main-vpc"
  }
}