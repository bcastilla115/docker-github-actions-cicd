provider "aws" {
  region = var.aws_region
  default_tags {
    tags = {
      Project     = var.project_name
      Environment = "staging"
      ManagedBy   = "Terraform"
    }
  }
}

data "aws_partition" "current" {}
data "aws_caller_identity" "current" {}
data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  name         = "${var.project_name}-staging"
  az           = var.availability_zone != null ? var.availability_zone : data.aws_availability_zones.available.names[0]
  image_repo   = "ghcr.io/${lower(var.github_repository)}"
  oidc_url     = "token.actions.githubusercontent.com"
  oidc_subject = var.github_oidc_subject
  oidc_arn     = var.create_oidc_provider ? aws_iam_openid_connect_provider.github[0].arn : var.oidc_provider_arn
}
