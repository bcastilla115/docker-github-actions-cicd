resource "aws_instance" "staging" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.staging.id]
  associate_public_ip_address = true
  iam_instance_profile        = aws_iam_instance_profile.staging.name
  # Cloud-init accepts gzip-compressed user data, below EC2's size limit.
  user_data_base64 = base64gzip(templatefile("${path.module}/user-data.sh", {
    image_repo     = local.image_repo
    postgres_image = var.postgres_image
    compose_b64    = filebase64("${path.module}/../compose.staging.yaml")
    seed_b64       = filebase64("${path.module}/../db/init.sql")
    common_b64     = filebase64("${path.module}/../scripts/common.sh")
    deploy_b64     = filebase64("${path.module}/../scripts/deploy.sh")
    rollback_b64   = filebase64("${path.module}/../scripts/rollback.sh")
    smoke_b64      = filebase64("${path.module}/../scripts/smoke-test.sh")
  }))
  user_data_replace_on_change = true
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }
  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.root_volume_size
    encrypted             = true
    delete_on_termination = true
  }
  credit_specification {
    cpu_credits = "standard"
  }
  tags        = { Name = local.name }
  volume_tags = { Project = var.project_name, Environment = "staging", ManagedBy = "Terraform" }
  depends_on = [
    aws_route.internet,
    aws_route_table_association.public,
    aws_iam_role_policy_attachment.ssm_agent,
    aws_vpc_security_group_egress_rule.https,
    aws_vpc_security_group_egress_rule.http
  ]
}
