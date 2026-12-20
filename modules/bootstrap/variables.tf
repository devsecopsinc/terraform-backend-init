variable "env" {
  description = "Infrastructure environment name and stage(type)."
  type = object({
    application = string
    stage       = string
  })
}

variable "region" {
  description = "Main (current) and AWS global (us-east-1) regions."
  type = object({
    current = string
    global  = string
  })
}

variable "is_prod" {
  description = "Defines if environment is in production."
  type        = bool
  default     = false
}

variable "github_iam_restricted" {
  description = "Enables the IAM Deny policy for dangerous actions on the CI/CD role. Set to false to temporarily bypass restrictions."
  type        = bool
  default     = true
}

variable "github" {
  description = "GitHub Actions OIDC configuration."
  type = object({
    url            = optional(string, "https://token.actions.githubusercontent.com")
    client_id_list = optional(list(string), ["sts.amazonaws.com"])
    organization   = string
    repositories   = list(string)
  })
  default = {
    url            = "https://token.actions.githubusercontent.com"
    client_id_list = ["sts.amazonaws.com"]
    organization   = "acme-corp"
    repositories   = ["acme-infrastructure"]
  }
}
