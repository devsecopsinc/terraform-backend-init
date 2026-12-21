locals {
  owner           = split("/", var.repository)[0]
  repository_name = split("/", var.repository)[1]
  # IAM names are unique per account, which several repositories share
  name = "${local.repository_name}-${var.environment}"
}
