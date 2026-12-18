locals {
  tags = {
    Project     = "crm"
    Environment = "dev-qa"
    Terraform   = "true"
  }
}

module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "21.20.0"

  name               = var.cluster_name
  kubernetes_version = var.kubernetes_version
  endpoint_public_access       = true
  endpoint_private_access      = true
  endpoint_public_access_cidrs = var.admin_cidrs
  enable_cluster_creator_admin_permissions = true
  compute_config = {
    enabled    = true
    node_pools = ["general-purpose"]
  }
  vpc_id     = local.vpc_id
  subnet_ids = local.private_subnet_ids
  tags       = local.tags
  depends_on = [terraform_data.network_guard, aws_route_table_association.private]
}