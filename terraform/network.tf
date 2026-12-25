resource "aws_vpc" "staging" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = { Name = local.name }
}
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.staging.id
  cidr_block              = var.subnet_cidr
  availability_zone       = local.az
  map_public_ip_on_launch = false
  tags                    = { Name = "${local.name}-public" }
}
resource "aws_internet_gateway" "staging" {
  vpc_id = aws_vpc.staging.id
  tags   = { Name = local.name }
}
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.staging.id
  tags   = { Name = "${local.name}-public" }
}
resource "aws_route" "internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.staging.id
}
resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}
resource "aws_security_group" "staging" {
  name        = local.name
  description = "No ingress; outbound HTTPS and package setup HTTP only"
  vpc_id      = aws_vpc.staging.id
  tags        = { Name = local.name }
}
resource "aws_vpc_security_group_egress_rule" "https" {
  security_group_id = aws_security_group.staging.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  description       = "SSM, GHCR, Docker registry and package updates"
}
resource "aws_vpc_security_group_egress_rule" "http" {
  security_group_id = aws_security_group.staging.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  description       = "Ubuntu package mirrors used during bootstrap"
}
