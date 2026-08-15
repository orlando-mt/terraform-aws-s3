output "bucket_arn" {
  description = "ARN of the bucket"
  value       = module.s3.bucket_arn
}

output "bucket_regional_domain_name" {
  description = "Origin domain to use in CloudFront"
  value       = module.s3.bucket_regional_domain_name
}
