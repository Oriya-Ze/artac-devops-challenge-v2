# Image tag currently deployed. Terraform creates it once; afterwards CI owns
# the value (aws ssm put-parameter --overwrite), so value changes are ignored.
# Instances read it at boot (user_data) and during deploys.
resource "aws_ssm_parameter" "image_tag" {
  name        = "/${var.project_name}/image_tag"
  description = "Image tag of ${var.docker_image_repo} currently deployed; managed by CI"
  type        = "String"
  value       = "latest"

  tags = {
    Project = var.project_name
  }

  lifecycle {
    ignore_changes = [value]
  }
}
