# Reuse mode: look up, never modify, the existing networking resources.
data "aws_vpc" "existing" {
  count = var.create_network ? 0 : 1
  id    = var.vpc_id
}
data "aws_subnet" "existing" {
  for_each = var.create_network ? toset([]) : toset(var.subnet_ids)
  id       = each.value
}
# Optional dedicated network. One NAT is a lab cost/resilience compromise.
data "aws_availability_zones" "available" {
  count = var.create_network ? 1 : 0
  state = "available"
  filter {
    name   = "zone-type"
    values = ["availability-zone"]
  }
}
locals {
  zones = var.create_network ? slice(sort(data.aws_availability_zones.available[0].names), 0, 2) : []
  vpc_id = var.create_network ? aws_vpc.lab[0].id : data.aws_vpc.existing[0].id
  private_subnet_ids = var.create_network ? aws_subnet.private[*].id : var.subnet_ids
}
resource "terraform_data" "network_guard" {
  input = local.vpc_id
  lifecycle {
    precondition {
      condition = var.create_network ? true : (
        data.aws_vpc.existing[0].enable_dns_support && data.aws_vpc.existing[0].enable_dns_hostnames &&
        length(toset([for s in data.aws_subnet.existing : s.availability_zone])) >= 2 &&
        alltrue([for s in data.aws_subnet.existing : s.vpc_id == var.vpc_id && s.available_ip_address_count >= 16 && !s.map_public_ip_on_launch])
      )
      error_message = "Reuse mode requires DNS, at least two AZs, adequate free IPs, the same VPC, and no automatic public IPv4. Run preflight to verify routes as well."
    }
  }
}
resource "aws_vpc" "lab" {
  count                = var.create_network ? 1 : 0
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags = { Name = "crm-platform-vpc" }
}
resource "aws_internet_gateway" "lab" {
  count  = var.create_network ? 1 : 0
  vpc_id = aws_vpc.lab[0].id
}
resource "aws_subnet" "public" {
  count                   = length(local.zones)
  vpc_id                  = aws_vpc.lab[0].id
  availability_zone       = local.zones[count.index]
  cidr_block              = cidrsubnet(var.vpc_cidr, 8, count.index)
  map_public_ip_on_launch = false
  tags = {
    Name = "crm-public-${local.zones[count.index]}"
    "kubernetes.io/role/elb" = "1"
  }
}
resource "aws_subnet" "private" {
  count                   = length(local.zones)
  vpc_id                  = aws_vpc.lab[0].id
  availability_zone       = local.zones[count.index]
  cidr_block              = cidrsubnet(var.vpc_cidr, 4, count.index + 1)
  map_public_ip_on_launch = false
  tags = {
    Name = "crm-private-${local.zones[count.index]}"
    "kubernetes.io/role/internal-elb" = "1"
  }
}
resource "aws_route_table" "public" {
  count  = var.create_network ? 1 : 0
  vpc_id = aws_vpc.lab[0].id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.lab[0].id
  }
}
resource "aws_route_table_association" "public" {
  count          = length(local.zones)
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public[0].id
}
resource "aws_eip" "nat" {
  count  = var.create_network ? 1 : 0
  domain = "vpc"
}
resource "aws_nat_gateway" "lab" {
  count         = var.create_network ? 1 : 0
  allocation_id = aws_eip.nat[0].id
  subnet_id     = aws_subnet.public[0].id
  depends_on    = [aws_internet_gateway.lab, aws_route_table_association.public]
}
resource "aws_route_table" "private" {
  count  = var.create_network ? 1 : 0
  vpc_id = aws_vpc.lab[0].id
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.lab[0].id
  }
}
resource "aws_route_table_association" "private" {
  count          = length(local.zones)
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private[0].id
}