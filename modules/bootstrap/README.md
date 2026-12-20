# Bootstrap Module

This module sets up secure CI/CD integration with GitHub Actions using OIDC, eliminating the need for long-lived AWS keys.

## Features

*   **Keyless Auth**: Uses OIDC for secure, short-lived authentication from GitHub Actions.
*   **CI/CD Role**: Provisions an IAM role for pipeline execution with strict trust policies.
*   **Guardrails**: Attaches a "Deny Dangerous Actions" policy to prevent critical account-level destruction (e.g., deleting CloudTrail or the Organization).
*   **Zero-Config**: Automatically configures GitHub repository environments and secrets.

## Usage

```hcl
module "bootstrap" {
  source = "./modules/bootstrap"

  env     = var.env      # { application = "...", stage = "..." }
  region  = var.region   # { current = "...", global = "..." }
  is_prod = var.is_prod
}
```

## Inputs

| Name | Description | Default |
|------|-------------|---------|
| `env` | Application name and stage | - |
| `region` | AWS region configuration | - |
| `is_prod` | Production flag | `false` |
| `github_iam_restricted` | Enable dangerous action restrictions | `true` |
| `github` | GitHub OIDC config (org, repos) | *acme-infrastructure* |
