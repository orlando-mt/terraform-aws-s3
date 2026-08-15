variable "bucket_name" {
  description = "Name of the bucket. Must be globally unique"
  type        = string
}

variable "force_destroy" {
  description = "Allow destroying a bucket that still contains objects. Keep false for anything holding real data"
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags applied to the bucket"
  type        = map(string)
  default     = {}
}

# --- Access controls -------------------------------------------------------

variable "block_public_access" {
  description = "Block all forms of public access. Leave true and serve public content through CloudFront"
  type        = bool
  default     = true
}

variable "object_ownership" {
  description = "Object ownership: BucketOwnerEnforced disables ACLs entirely (recommended)"
  type        = string
  default     = "BucketOwnerEnforced"

  validation {
    condition     = contains(["BucketOwnerEnforced", "BucketOwnerPreferred", "ObjectWriter"], var.object_ownership)
    error_message = "object_ownership must be BucketOwnerEnforced, BucketOwnerPreferred or ObjectWriter."
  }
}

# --- Versioning and encryption ---------------------------------------------

variable "versioning_enabled" {
  description = "Enable object versioning, which protects against overwrites and deletions"
  type        = bool
  default     = true
}

variable "kms_key_arn" {
  description = "KMS key ARN for SSE-KMS. When null, SSE-S3 (AES256) is used"
  type        = string
  default     = null
}

variable "bucket_key_enabled" {
  description = "Enable S3 Bucket Keys with SSE-KMS, which cuts KMS request costs on read-heavy buckets"
  type        = bool
  default     = true
}

# --- Lifecycle -------------------------------------------------------------

variable "lifecycle_rules" {
  description = <<-EOT
    Lifecycle rules. Each entry supports:
      - id (required) and enabled (optional, true)
      - prefix (optional): scope the rule to a key prefix
      - transitions / noncurrent_version_transitions: lists of
        { days, storage_class }
      - expiration_days / noncurrent_version_expiration_days
      - abort_incomplete_multipart_upload_days: cleans up failed uploads,
        which are billed but invisible in the console
  EOT
  type = list(object({
    id      = string
    enabled = optional(bool, true)
    prefix  = optional(string)
    transitions = optional(list(object({
      days          = number
      storage_class = string
    })), [])
    expiration_days = optional(number)
    noncurrent_version_transitions = optional(list(object({
      days          = number
      storage_class = string
    })), [])
    noncurrent_version_expiration_days     = optional(number)
    abort_incomplete_multipart_upload_days = optional(number, 7)
  }))
  default = []
}

# --- Object Lock -----------------------------------------------------------

variable "object_lock_mode" {
  description = "Object Lock retention mode: GOVERNANCE, COMPLIANCE, or null to disable. Can only be set when the bucket is created"
  type        = string
  default     = null

  validation {
    condition     = var.object_lock_mode == null || contains(["GOVERNANCE", "COMPLIANCE"], coalesce(var.object_lock_mode, "GOVERNANCE"))
    error_message = "object_lock_mode must be GOVERNANCE, COMPLIANCE or null."
  }
}

variable "object_lock_retention_days" {
  description = "Default retention period in days when Object Lock is enabled"
  type        = number
  default     = 30
}

# --- Logging ---------------------------------------------------------------

variable "logging_target_bucket" {
  description = "Bucket receiving access logs. Must be a different bucket"
  type        = string
  default     = null
}

variable "logging_target_prefix" {
  description = "Prefix for the access logs (defaults to <bucket_name>/)"
  type        = string
  default     = null
}

# --- CORS and website ------------------------------------------------------

variable "cors_rules" {
  description = "CORS rules, needed when a browser calls the bucket directly"
  type = list(object({
    allowed_methods = list(string)
    allowed_origins = list(string)
    allowed_headers = optional(list(string))
    expose_headers  = optional(list(string))
    max_age_seconds = optional(number)
  }))
  default = []
}

variable "website_enabled" {
  description = "Enable the S3 website endpoint. HTTP only, no TLS: prefer CloudFront with OAC for production sites"
  type        = bool
  default     = false
}

variable "website_index_document" {
  description = "Index document for the website endpoint"
  type        = string
  default     = "index.html"
}

variable "website_error_document" {
  description = "Error document for the website endpoint"
  type        = string
  default     = null
}

# --- Policy ----------------------------------------------------------------

variable "cloudfront_distribution_arn" {
  description = "ARN of a CloudFront distribution granted read access through Origin Access Control"
  type        = string
  default     = null
}

variable "allowed_vpc_endpoint_ids" {
  description = "When set, every request must arrive through one of these VPC endpoints. Makes the bucket unreachable from the internet even with valid credentials"
  type        = list(string)
  default     = []
}

variable "policy_statements" {
  description = "Additional bucket policy statements"
  type = list(object({
    sid       = optional(string)
    effect    = optional(string, "Allow")
    actions   = list(string)
    resources = optional(list(string))
    principals = optional(list(object({
      type        = string
      identifiers = list(string)
    })), [])
    conditions = optional(list(object({
      test     = string
      variable = string
      values   = list(string)
    })), [])
  }))
  default = []
}

# --- Notifications ---------------------------------------------------------

variable "sqs_notifications" {
  description = "Event notifications to SQS queues, keyed by notification id"
  type = map(object({
    arn           = string
    events        = list(string)
    filter_prefix = optional(string)
    filter_suffix = optional(string)
  }))
  default = {}
}

variable "sns_notifications" {
  description = "Event notifications to SNS topics, keyed by notification id"
  type = map(object({
    arn           = string
    events        = list(string)
    filter_prefix = optional(string)
    filter_suffix = optional(string)
  }))
  default = {}
}

variable "lambda_notifications" {
  description = "Event notifications to Lambda functions, keyed by notification id"
  type = map(object({
    arn           = string
    events        = list(string)
    filter_prefix = optional(string)
    filter_suffix = optional(string)
  }))
  default = {}
}
