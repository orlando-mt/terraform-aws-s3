region      = "us-east-1"
bucket_name = "example-app-data-000000000000" # must be globally unique

versioning_enabled = true

# Use a customer managed key; null falls back to SSE-S3
# kms_key_arn = "arn:aws:kms:us-east-1:123456789012:key/00000000-0000-0000-0000-000000000000"

# Tier objects down as they age, and clean up old versions and failed uploads
lifecycle_rules = [
  {
    id     = "archive-and-expire"
    prefix = "uploads/"

    transitions = [
      { days = 30, storage_class = "STANDARD_IA" },
      { days = 90, storage_class = "GLACIER_IR" }
    ]

    expiration_days = 365

    noncurrent_version_transitions = [
      { days = 30, storage_class = "STANDARD_IA" }
    ]
    noncurrent_version_expiration_days = 90

    # Incomplete multipart uploads are billed but invisible in the console
    abort_incomplete_multipart_upload_days = 7
  }
]

# Access logs go to a separate bucket
# logging_target_bucket = "example-access-logs-000000000000"

# Make the bucket unreachable from the internet: every request must come
# through the VPC Gateway endpoint
# allowed_vpc_endpoint_ids = ["vpce-00000000000000000"]

# Notify a queue whenever an object lands under uploads/
sqs_notifications = {
  new-upload = {
    arn           = "arn:aws:sqs:us-east-1:123456789012:example-jobs"
    events        = ["s3:ObjectCreated:*"]
    filter_prefix = "uploads/"
  }
}

tags = {
  Project   = "example"
  ManagedBy = "terraform"
}
