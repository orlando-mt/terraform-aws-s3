output "bucket_id" {
  description = "Name of the bucket"
  value       = aws_s3_bucket.this.id
}

output "bucket_arn" {
  description = "ARN of the bucket"
  value       = aws_s3_bucket.this.arn
}

output "bucket_domain_name" {
  description = "Global domain name of the bucket"
  value       = aws_s3_bucket.this.bucket_domain_name
}

output "bucket_regional_domain_name" {
  description = "Regional domain name, used as the CloudFront origin"
  value       = aws_s3_bucket.this.bucket_regional_domain_name
}

output "bucket_region" {
  description = "Region the bucket lives in"
  value       = aws_s3_bucket.this.region
}

output "hosted_zone_id" {
  description = "Route53 hosted zone ID of the bucket's region"
  value       = aws_s3_bucket.this.hosted_zone_id
}

output "website_endpoint" {
  description = "S3 website endpoint (null when the website configuration is disabled)"
  value       = var.website_enabled ? aws_s3_bucket_website_configuration.this[0].website_endpoint : null
}

output "website_domain" {
  description = "Domain of the website endpoint, for Route53 alias records"
  value       = var.website_enabled ? aws_s3_bucket_website_configuration.this[0].website_domain : null
}

output "replication_role_arn" {
  description = "ARN of the replication role (null when replication is not configured)"
  value       = length(var.replication_rules) > 0 ? aws_iam_role.replication[0].arn : null
}
