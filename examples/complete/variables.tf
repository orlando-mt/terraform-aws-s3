variable "region" {
  description = "AWS region"
  type        = string
}

variable "bucket_name" {
  description = "Globally unique bucket name"
  type        = string
}

variable "versioning_enabled" {
  description = "Enable versioning"
  type        = bool
  default     = true
}

variable "kms_key_arn" {
  description = "KMS key for SSE-KMS (null uses SSE-S3)"
  type        = string
  default     = null
}

variable "lifecycle_rules" {
  description = "Lifecycle rules"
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

variable "logging_target_bucket" {
  description = "Bucket receiving access logs"
  type        = string
  default     = null
}

variable "allowed_vpc_endpoint_ids" {
  description = "VPC endpoints allowed to reach the bucket"
  type        = list(string)
  default     = []
}

variable "sqs_notifications" {
  description = "Event notifications to SQS"
  type = map(object({
    arn           = string
    events        = list(string)
    filter_prefix = optional(string)
    filter_suffix = optional(string)
  }))
  default = {}
}

variable "tags" {
  description = "Tags applied to the bucket"
  type        = map(string)
  default     = {}
}
