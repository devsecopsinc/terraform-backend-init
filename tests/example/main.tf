terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.75.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

variable "name" {
  description = "Prefix of the resource names."
  type        = string
  default     = "example"
}

resource "aws_sqs_queue" "this" {
  name                    = "${var.name}-jobs"
  sqs_managed_sse_enabled = true
}

resource "aws_dynamodb_table" "this" {
  name         = "${var.name}-items"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }
}

resource "aws_iam_role" "this" {
  name = "${var.name}-reader"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy" "this" {
  name = "read"
  role = aws_iam_role.this.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action   = ["dynamodb:GetItem", "sqs:ReceiveMessage"]
      Effect   = "Allow"
      Resource = [aws_dynamodb_table.this.arn, aws_sqs_queue.this.arn]
    }]
  })
}
