locals {
  # Tags to be added to all project-managed resources
  common_tags = {
    Project   = "terraform-vpc-project"
    ManagedBy = "Terraform"
  }
}