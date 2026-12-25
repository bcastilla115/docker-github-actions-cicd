output "instance_id" {
  value       = aws_instance.staging.id
  description = "GitHub staging variable STAGING_INSTANCE_ID"
}
output "deploy_role_arn" {
  value       = aws_iam_role.deploy.arn
  description = "GitHub staging variable AWS_ROLE_ARN"
}
output "aws_region" {
  value = var.aws_region
}
output "image_repository" {
  value = local.image_repo
}
output "vpc_id" {
  value = aws_vpc.staging.id
}
