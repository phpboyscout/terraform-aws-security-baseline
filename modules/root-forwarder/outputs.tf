output "rule_arn" {
  description = "ARN of the forwarding EventBridge rule."
  value       = aws_cloudwatch_event_rule.root.arn
}

output "role_arn" {
  description = "ARN of the IAM role EventBridge uses to forward events."
  value       = aws_iam_role.forward.arn
}
