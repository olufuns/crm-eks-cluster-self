variable "region" {
  type    = string
  default = "eu-west-2"
}
variable "account_id" {
  type = string
  validation {
    condition     = can(regex("^[0-9]{12}$", var.account_id))
    error_message = "Specify a 12-digit AWS account ID."
  }
}
variable "cluster_name" {
  type    = string
  default = "crm-eks-cluster"
}
variable "kubernetes_version" {
  type    = string
  default = "1.36"
}
variable "create_network" {
  type        = bool
  default     = false
  description = "Create a dedicated two-AZ VPC with one NAT gateway rather than reuse existing network."
}
variable "vpc_id" {
  type    = string
  default = null
}
variable "subnet_ids" {
  type    = list(string)
  default = []
}
variable "vpc_cidr" {
  type    = string
  default = "10.42.0.0/16"
}
variable "admin_cidrs" {
  type = list(string)
  validation {
    condition = length(var.admin_cidrs) > 0 && alltrue([
      for cidr in var.admin_cidrs : can(cidrnetmask(cidr)) && endswith(cidr, "/32") && cidr != "0.0.0.0/32"
    ])
    error_message = "Set at least one trusted IPv4 /32; run scripts/configure-ip.sh."
  }
}
variable "image_repository" {
  type    = string
  default = "crm-app"
}
variable "chart_repository" {
  type    = string
  default = "charts/crm-chart"
}