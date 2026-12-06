output "certificate_arn" {
  description = "ARN of the ACM certificate"
  value       = aws_acm_certificate.app.arn
}

output "validation_records" {
  description = "Add these CNAME records at the DNS provider (DNS only, not proxied); keep them so ACM can auto-renew"
  value = [
    for o in aws_acm_certificate.app.domain_validation_options : {
      name  = o.resource_record_name
      type  = o.resource_record_type
      value = o.resource_record_value
    }
  ]
}
