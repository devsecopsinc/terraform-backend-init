terraform {
  required_version = ">= 1.10"

  # The caller pins the versions, the module accepts the ones it was validated with
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.57, < 7.0"
    }
    github = {
      source  = "integrations/github"
      version = "~> 6.13"
    }
  }
}
