variable "main_vpc_cidr" {
  description = "CIDR block to use for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "ec2_instances" {
  description = "Names and instance types to use for the EC2s in the VPC"
  type        = map(string)
  default = {
    "main-vpc-web-server"     = "t2.micro"
    "main-vpc-database"       = "t2.micro"
    "main-vpc-business-logic" = "t2.micro"
  }
}