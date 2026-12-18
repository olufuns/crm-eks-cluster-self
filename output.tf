output "region" { value = var.region }
output "account_id" { value = var.account_id }
output "cluster_name" { value = var.cluster_name }
output "vpc_id" { value = local.vpc_id }
output "subnet_ids" { value = local.private_subnet_ids }
output "image_repository_url" { value = aws_ecr_repository.image.repository_url }
output "chart_repository_url" { value = aws_ecr_repository.chart.repository_url }
output "registry" { value = "${var.account_id}.dkr.ecr.${var.region}.amazonaws.com" }