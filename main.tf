# Create the VPC
resource "aws_vpc" "main_vpc" {
  cidr_block           = var.main_vpc_cidr
  enable_dns_support   = true # Enable DNS resolution for main_vpc thru AWS's resolver
  enable_dns_hostnames = true # Any EC2 instances added to the VPC will receive DNS hostnames

  tags = merge(local.common_tags, {
    Name = "main-vpc"
  })
}

# Create a subnet for the VPC
resource "aws_subnet" "main_vpc_subnet" {
  vpc_id = aws_vpc.main_vpc.id # main_vpc's ID

  cidr_block = cidrsubnet(var.main_vpc_cidr, 8, 1) # 10.0.1.0/24; Second subnet in the range

  map_public_ip_on_launch = true # For public Internet connectivity

  availability_zone = data.aws_availability_zones.current_region_azs.names[0]

  tags = merge(local.common_tags, {
    Name = "main-vpc-subnet"
  })
}

# Create a route table for the VPC
resource "aws_route_table" "main_vpc_route_table" {
  vpc_id = aws_vpc.main_vpc.id

  tags = merge(local.common_tags, {
    Name = "main-vpc-route-table"
  })
}

# Connect the subnet to the route table
resource "aws_route_table_association" "main_vpc_route_table_association" {
  subnet_id      = aws_subnet.main_vpc_subnet.id
  route_table_id = aws_route_table.main_vpc_route_table.id
}

# Create multiple EC2 instances for the VPC, using for_each to iterate over a map
resource "aws_instance" "main_vpc_instances" {
  for_each = var.ec2_instances

  ami                         = data.aws_ssm_parameter.amazon_linux_2023.value
  instance_type               = each.value # All t2.micro
  subnet_id                   = aws_subnet.main_vpc_subnet.id
  associate_public_ip_address = true

  user_data = file("${path.module}/user_data.sh") # On first boot, update packages and install tree

  metadata_options {
    http_endpoint = "enabled"  # Enable IMDSv2 on the instances
    http_tokens   = "required" # Make the metadata service available on the instances for IMDSv2
  }

  tags = merge(local.common_tags, {
    Name = each.key
  })
}

# Create a security group for the VPC
resource "aws_security_group" "main_vpc_security_group" {
  name        = "main-vpc-sg"
  description = "Security group for the main VPC"
  vpc_id      = aws_vpc.main_vpc.id

  tags = merge(local.common_tags, {
    Name = "main-vpc-sg"
  })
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

# Create egress rule for the VPC's security group: Allow all outbound IPv4 traffic; VPC-internal and Internet-bound
resource "aws_vpc_security_group_egress_rule" "main_vpc_sg_outbound_rule" {
  security_group_id = aws_security_group.main_vpc_security_group.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"

  description = "Allow all outbound IPv4 traffic; VPC-internal and Internet-bound"
}

# Create internet gateway for the VPC to provide public Internet connectivity
resource "aws_internet_gateway" "main_vpc_igw" {
  vpc_id = aws_vpc.main_vpc.id

  tags = merge(local.common_tags, {
    Name = "main-vpc-igw"
  })
}

# Create default route for Internet-bound traffic
resource "aws_route" "main_vpc_default_route" {
  route_table_id         = aws_route_table.main_vpc_route_table.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.main_vpc_igw.id
}

# Create second subnet in a different availability zone
resource "aws_subnet" "main_vpc_secondary_subnet" {
  vpc_id = aws_vpc.main_vpc.id

  availability_zone       = data.aws_availability_zones.current_region_azs.names[1]
  cidr_block              = cidrsubnet(var.main_vpc_cidr, 8, 2) # 10.0.2.0/24; Third subnet in the range
  map_public_ip_on_launch = true

  tags = merge(local.common_tags, {
    Name = "main-vpc-secondary-subnet"
  })
}

# Connect the secondary subnet to the existing route table
resource "aws_route_table_association" "name" {
  subnet_id      = aws_subnet.main_vpc_secondary_subnet.id
  route_table_id = aws_route_table.main_vpc_route_table.id
}

# Create CloudWatch Logs group to store flow logs from the VPC
resource "aws_cloudwatch_log_group" "main_vpc_flow_logs" {
  name              = "/aws/vpc/${aws_vpc.main_vpc.id}/flow-logs"
  retention_in_days = 7

  tags = merge(local.common_tags, {
    Name = "main-vpc-flow-logs"
  })
}

# Create IAM role for the Flow Logs service to assume
resource "aws_iam_role" "main_vpc_flow_logs_role" {
  name = "main-vpc-flow-logs-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "vpc-flow-logs.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = merge(local.common_tags, {
    Name = "main-vpc-flow-logs-role"
  })
}

# Create IAM policy for the main VPC flow logs IAM role
resource "aws_iam_role_policy" "main_vpc_flow_logs_policy" {
  name = "main-vpc-flow-logs-role-policy"
  role = aws_iam_role.main_vpc_flow_logs_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents",
          "logs:DescribeLogGroups",
          "logs:DescribeLogStreams",
        ]
        Resource = "*"
      }
    ]
  })
}

# Create the flow log for the VPC
resource "aws_flow_log" "main_vpc_flow_log" {
  vpc_id               = aws_vpc.main_vpc.id
  traffic_type         = "ALL" # This can be made more specific later on
  log_destination_type = "cloud-watch-logs"
  log_destination      = aws_cloudwatch_log_group.main_vpc_flow_logs.arn
  iam_role_arn         = aws_iam_role.main_vpc_flow_logs_role.arn

  # Tell Terraform the IAM role policy must be created first
  depends_on = [
    aws_iam_role_policy.main_vpc_flow_logs_policy,
  ]

  tags = merge(local.common_tags, {
    Name = "main-vpc-flow-log"
  })
}