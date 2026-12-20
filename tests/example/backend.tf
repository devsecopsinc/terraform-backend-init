terraform {
  backend "s3" {
    bucket = "example-terraform-state"
    key    = "shop/api/prod/terraform.tfstate"
    region = "us-east-1"

    # The emulator has no per-bucket host names
    use_path_style = true
  }
}
