## General AWS Lookups ##

# Fetch region being used by the aws provider
data "aws_region" "current_region" {}

# Fetch availability Zones in the current region
data "aws_availability_zones" "current_region_azs" {
  state = "available"

  filter { # Exclude local zones
    name   = "zone-type"
    values = ["availability-zone"]
  }
}

# Fetch account and identity being used by Terraform
data "aws_caller_identity" "current_caller" {}



## Project Focused Lookups ##

# Fetch latest Amazon Linux AMI to use for the VPC's EC2 instances
data "aws_ssm_parameter" "amazon_linux_2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

# Fetch all existing VPCs
data "aws_vpcs" "existing_vpcs" {}

# Fetch all existing EC2 instances
data "aws_instances" "existing_instances" {}

# Fetch all existing security groups
data "aws_security_groups" "existing_secgroups" {}