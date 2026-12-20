provider "github" {
  owner = var.github.organization
}

#### IAM
data "tls_certificate" "github_oidc" {
  url = "${var.github.url}/.well-known/openid-configuration"
}

resource "aws_iam_openid_connect_provider" "github" {
  url             = var.github.url
  client_id_list  = var.github.client_id_list
  thumbprint_list = [for cert in data.tls_certificate.github_oidc.certificates : cert.sha1_fingerprint]
}

resource "aws_iam_role" "github" {
  name        = "${local.name}-github"
  description = "Role for GitHub repositories"
  path        = "/ci/"

  assume_role_policy = data.aws_iam_policy_document.github.json
}

resource "aws_iam_role_policy_attachment" "github_admin" {
  role       = aws_iam_role.github.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

resource "aws_iam_role_policy_attachment" "github_deny" {
  count = var.github_iam_restricted ? 1 : 0

  role       = aws_iam_role.github.name
  policy_arn = aws_iam_policy.deny_dangerous_actions.arn
}

resource "aws_iam_policy" "deny_dangerous_actions" {
  name        = "${local.name}-deny-dangerous-actions"
  description = "Deny dangerous actions for CI/CD role"
  policy      = data.aws_iam_policy_document.deny_dangerous_actions.json
}

data "aws_iam_policy_document" "deny_dangerous_actions" {
  # Account & Organization Management
  statement {
    sid    = "DenyOrgAndAccountChanges"
    effect = "Deny"
    actions = [
      "organizations:LeaveOrganization",
      "organizations:DeleteOrganization",
      "account:CloseAccount",
      "account:DeleteAlternativeContact",
      "account:PutAlternativeContact",
      "billing:*"
    ]
    resources = ["*"]
  }

  # Logging & Audit Protection
  statement {
    sid    = "DenyLoggingTampering"
    effect = "Deny"
    actions = [
      "cloudtrail:DeleteTrail",
      "cloudtrail:StopLogging",
      "cloudtrail:UpdateTrail",
      "s3:PutBucketLogging"
    ]
    resources = ["*"]
  }

  # Security Services Protection
  statement {
    sid    = "DenySecurityServiceDisabling"
    effect = "Deny"
    actions = [
      "guardduty:DeleteDetector",
      "guardduty:DisassociateMembers",
      "config:DeleteDeliveryChannel",
      "config:DeleteConfigurationRecorder",
      "config:StopConfigurationRecorder",
      "securityhub:DisableSecurityHub",
      "securityhub:DeleteHub"
    ]
    resources = ["*"]
  }

  # Networking
  statement {
    sid    = "DenyNetworkPerimeterChanges"
    effect = "Deny"
    actions = [
      "directconnect:*",
      "ec2:CreateVpnConnection",
      "ec2:DeleteVpnGateway"
    ]
    resources = ["*"]
  }

  # IAM Privilege Escalation & Backdoors
  statement {
    sid    = "DenyIAMBackdoors"
    effect = "Deny"
    actions = [
      "iam:CreateAccessKey",
      "iam:CreateLoginProfile",
      "iam:UpdateLoginProfile",
      "iam:CreateUser"
    ]
    resources = ["*"]
  }
}

data "aws_iam_policy_document" "github" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }
    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values = [
        for repo in var.github.repositories : "repo:${var.github.organization}/${repo}:*"
      ]
    }
  }
}

#### VARIABLES
locals {
  repo_list = toset([for repo in var.github.repositories : "${var.github.organization}/${repo}"])
  github_variables = {
    AWS_ROLE_ARN = aws_iam_role.github.arn
    AWS_REGION   = var.region.current
  }
  repo_variable_combinations = [
    for pair in setproduct(local.repo_list, keys(local.github_variables)) : {
      repo_full_name = pair[0]
      var_name       = pair[1]
      var_value      = local.github_variables[pair[1]]
    }
  ]
  github_env_vars = {
    for item in local.repo_variable_combinations : "${item.repo_full_name}:${item.var_name}" => item
  }
}

data "github_repository" "repo" {
  for_each = local.repo_list

  full_name = each.value
}

resource "github_repository_environment" "main" {
  for_each = local.repo_list

  repository  = data.github_repository.repo[each.value].name
  environment = local.name
}

resource "github_actions_environment_variable" "main" {
  for_each = local.github_env_vars

  repository    = data.github_repository.repo[each.value.repo_full_name].name
  environment   = local.name
  variable_name = each.value.var_name
  value         = each.value.var_value != "" ? each.value.var_value : "empty"

  lifecycle {
    ignore_changes = [value]
  }
}
