# terraform-backend-init

Initialize Terraform S3 backend with all required AWS resources in a single idempotent script.

## What it does

- Creates a **log bucket** with access logging policies, lifecycle rules, and support for CloudTrail/ALB/NLB/WAF logs.
- Creates a **state bucket** with versioning, object-lock (governance mode), delete protection, and server access logging.
- Provisions a **DynamoDB lock table** for Terraform versions below 1.10 (skipped when native S3 locking is available).
- Downloads **tfvars** from SSM Parameter Store or creates an empty placeholder, with checksum drift detection.
- Detects the current directory relative to the repo root for **state key naming**.
- Supports both CI (`TARGET_ENV`) and local (`AWS_PROFILE`) environment resolution.

## Prerequisites

- `aws` CLI configured with valid credentials
- `terraform` >= 1.0
- `sha256sum`, `jq`

## Usage

```bash
# Local (uses AWS_PROFILE as environment name)
export AWS_PROFILE=staging
export AWS_REGION=us-east-1
./init.sh

# CI (uses TARGET_ENV as environment name)
export TARGET_ENV=production
export AWS_REGION=us-east-1
./init.sh
```

### GitHub Actions

```yaml
- uses: hashicorp/setup-terraform@dfe3c3f87815947d99a8997f908cb6525fc44e9e # v4.0.1
  with:
    terraform_wrapper: false
- uses: OWNER/terraform-backend-init@COMMIT_SHA # v0.0.3
  with:
    target-env: production
    working-directory: terraform
```

See [examples/deploy.yml](examples/deploy.yml) for a full workflow.

### Upload tfvars to SSM

The first run creates the parameter with the value `empty`, which makes `plan` fail. Fill it with the name the script logs as `ssm: checking`, after saving the current value:

```bash
aws ssm put-parameter \
  --name "$NAME" \
  --type "SecureString" \
  --value "$(cat terraform.tfvars)" \
  --overwrite
```

## Resource naming

All resources are scoped by environment name with an 8-char hash suffix:

| Resource | Pattern |
|----------|---------|
| State bucket | `{env}-terraform-state-{suffix}` |
| Log bucket | `{env}-logs-{suffix}` |
| Lock table | `{env}-terraform-lock-{suffix}` |
| SSM parameter | `/{env}/terraform/{dir}` |

`{dir}` is the path inside the repository, so two repositories with Terraform in the same folder share the state in one account. Use a fixed address for several repositories.

### Fixed address

To keep the state address in code, set it in the backend block as quoted strings, one per line:

```hcl
terraform {
  backend "s3" {
    bucket = "acme-terraform-state"
    key    = "shop/api/prod/terraform.tfstate"
    region = "us-east-1"
  }
}
```

The other names then follow the address, so several repositories can share one bucket:

| Resource | Name |
|----------|------|
| Log bucket | `acme-terraform-state-logs` |
| Lock table | `acme-terraform-state-lock` |
| SSM parameter | `/terraform/shop/api/prod` |

With workspaces, set `workspace_key_prefix = "shop/api"` and `key = "terraform.tfstate"`: workspace `dev` gets the state `shop/api/dev/terraform.tfstate` and the parameter `/terraform/shop/api/dev`. Running in the `default` workspace is rejected: its state would be at the bucket root.

The parameter is tagged with the `owner/name` of the `origin` remote. A repository whose key leads to a parameter tagged with another repository stops before touching anything. To hand a path over, change the `repo` tag.

### Moving an existing state

`terraform init -migrate-state` does not support moving out of a `cloud` block. Take the state out by hand:

```bash
terraform state pull >old.tfstate     # with the old backend
# replace the backend block, then
rm -r .terraform
./init.sh
terraform state push old.tfstate
terraform plan                        # must report no changes
```

`old.tfstate` holds secrets in plain text, delete it when the plan is clean.

## AWS profile setup

Create a named profile in `~/.aws/config`:

```ini
[profile internal-staging]
region     = us-east-1
output     = json
sso_session = my-sso

[sso-session my-sso]
sso_start_url   = https://your-org.awsapps.com/start
sso_region      = us-east-1
sso_registration_scopes = sso:account:access
```

Or with static credentials in `~/.aws/credentials`:

```ini
[internal-staging]
aws_access_key_id     = AKIA...
aws_secret_access_key = ...
```

Then use the profile:

```bash
export AWS_PROFILE=internal-staging
aws sts get-caller-identity   # verify access
./init.sh                     # run backend init
```

## Bootstrap module

The `modules/bootstrap/` directory contains a Terraform module for GitHub Actions OIDC integration:

- Keyless authentication using OIDC (no long-lived AWS keys)
- IAM role with configurable guardrails against dangerous actions
- Automatic GitHub repository environment and variable configuration

### Configuration

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` with your values:

```hcl
env = {
  application = "acme"
  stage       = "internal-staging"
}

region = {
  current = "us-west-1"
  global  = "us-east-1"
}

is_prod = false

github = {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
  organization   = "acme-corp"
  repositories   = ["acme-infrastructure"]
}
```

### Usage

```hcl
module "bootstrap" {
  source = "./modules/bootstrap"

  env     = var.env
  region  = var.region
  is_prod = var.is_prod

  github = var.github
}
```

See [modules/bootstrap/README.md](modules/bootstrap/README.md) for full input reference.

## GitHub Actions

See [.github/workflows/terraform-init.yml](.github/workflows/terraform-init.yml) for a reusable workflow example.

## License

MIT

## Tests

Both need only Docker:

```bash
./lint.sh        # every pre-commit hook
./tests/run.sh   # init.sh against a local AWS emulator
```

## License

[MIT](LICENSE)
