terraform {
    required_version = "1.12.2" # Version used on the Terraform Associate (004) exam

    required_providers {
      aws = {
        source = "hashicorp/aws"
        version = "~> 6.0"
      }
    }
}