# Container stdout/stderr, shipped by Docker's awslogs log driver on each
# instance (one log stream per instance ID).
resource "aws_cloudwatch_log_group" "app" {
  name              = "/${var.project_name}/app"
  retention_in_days = 14

  tags = {
    Project = var.project_name
  }
}
