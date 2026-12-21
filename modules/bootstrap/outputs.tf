output "role_arn" {
  description = "IAM role of the GitHub environment."
  value       = aws_iam_role.github.arn
}
