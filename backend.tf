terraform {
  backend "s3" {
    bucket       = "lam-project-terraform-state"
    key          = "crm-eks/terraform.tfstate"
    region       = "eu-west-2"
    encrypt      = true
    use_lockfile = true
  }
}