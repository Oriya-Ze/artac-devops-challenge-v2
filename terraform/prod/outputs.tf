output "app_url" {
  description = "Public URL of the API (after the DNS CNAME points to the ALB)"
  value       = "https://${var.domain_name}"
}

output "asg_name" {
  description = "Auto Scaling Group running the app"
  value       = aws_autoscaling_group.app.name
}

output "deploy_role_arn" {
  description = "IAM role ARN assumed by GitHub Actions to deploy via SSM"
  value       = aws_iam_role.github_deploy.arn
}

output "alb_dns_name" {
  description = "ALB DNS name; point a CNAME for var.domain_name here (DNS only, not proxied)"
  value       = aws_lb.app.dns_name
}

output "target_group_arn" {
  description = "Target group ARN for the app"
  value       = aws_lb_target_group.app.arn
}

output "image_tag_parameter_name" {
  description = "SSM parameter holding the deployed image tag (CI updates it)"
  value       = aws_ssm_parameter.image_tag.name
}

output "log_group_name" {
  description = "CloudWatch Logs group with the container logs"
  value       = aws_cloudwatch_log_group.app.name
}

output "alerts_topic_arn" {
  description = "SNS topic that receives CloudWatch alarms"
  value       = aws_sns_topic.alerts.arn
}
