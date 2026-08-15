provider "aws" {
  region = var.region
}

module "s3" {
  source = "../../"

  bucket_name = var.bucket_name

  versioning_enabled = var.versioning_enabled
  kms_key_arn        = var.kms_key_arn

  lifecycle_rules = var.lifecycle_rules

  logging_target_bucket = var.logging_target_bucket

  # Restrict every request to the VPC Gateway endpoint when one is provided
  allowed_vpc_endpoint_ids = var.allowed_vpc_endpoint_ids

  sqs_notifications = var.sqs_notifications

  tags = var.tags
}
