variable "aws_region" {
  type    = string
  default = "us-east-1"
}
variable "project_name" {
  type    = string
  default = "docker-cicd"
  validation {
    condition     = can(regex("^[a-z0-9-]{1,30}$", var.project_name))
    error_message = "Use a lowercase project name of 1-30 characters."
  }
}
variable "vpc_cidr" {
  type    = string
  default = "10.20.0.0/16"
}
variable "subnet_cidr" {
  type    = string
  default = "10.20.1.0/24"
}
variable "availability_zone" {
  type    = string
  default = null
}
variable "instance_type" {
  type    = string
  default = "t3.small"
  validation {
    condition     = contains(["t3.small", "t3.medium"], var.instance_type)
    error_message = "This lab uses x86 t3.small or t3.medium only."
  }
}
variable "root_volume_size" {
  type    = number
  default = 20
  validation {
    condition     = var.root_volume_size >= 16 && var.root_volume_size <= 32
    error_message = "Choose 16-32 GiB for this small lab."
  }
}
variable "ami_id" {
  type        = string
  description = "Verified official Ubuntu 24.04 LTS amd64 AMI ID in the selected region."
  validation {
    condition     = can(regex("^ami-[0-9a-f]{8,17}$", var.ami_id))
    error_message = "Supply a valid, verified Ubuntu AMI ID."
  }
}
variable "github_repository" {
  type    = string
  default = "bcastilla115/docker-github-actions-cicd"
  validation {
    condition     = can(regex("^[A-Za-z0-9_-]+/[A-Za-z0-9._-]+$", var.github_repository))
    error_message = "Supply OWNER/REPOSITORY."
  }
}
variable "github_oidc_subject" {
  type        = string
  description = "Required exact verified GitHub OIDC subject for the staging environment."
  validation {
    condition     = can(regex("^repo:[A-Za-z0-9_./:@-]+:environment:staging$", var.github_oidc_subject))
    error_message = "Subject must be an exact repo environment staging claim, never a wildcard."
  }
}
variable "create_oidc_provider" {
  type        = bool
  default     = false
  description = "True only if the AWS account does not have GitHub OIDC and this provider is dedicated to this lab."
}
variable "oidc_provider_arn" {
  type        = string
  default     = null
  description = "Existing GitHub OIDC provider ARN; never import or destroy a shared provider."
}
variable "postgres_image" {
  type        = string
  default     = "postgres:16-bookworm@sha256:13549a9e842d6c688c77087e518976f54fa998fb961eeb642e9f86ff0af27caa"
  description = "Official PostgreSQL 16 image; preferably tag@sha256 digest after verification."
  validation {
    condition     = can(regex("^postgres:16[0-9.a-z-]*(@sha256:[a-f0-9]{64})?$", var.postgres_image))
    error_message = "Use an official PostgreSQL 16 image reference."
  }
}
