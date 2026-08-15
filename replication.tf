# ---------------------------------------------------------------------------
# Cross-region replication.
#
# The replication role is created here because it exists only to serve this
# bucket's replication rules and its permissions are not a choice.
# Replication requires versioning on both the source and destination.
# ---------------------------------------------------------------------------

resource "aws_iam_role" "replication" {
  count = length(var.replication_rules) > 0 ? 1 : 0

  name        = coalesce(var.replication_role_name, "${var.bucket_name}-replication")
  description = "Replication role for ${var.bucket_name}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect    = "Allow"
        Principal = { Service = "s3.amazonaws.com" }
        Action    = "sts:AssumeRole"
      }
    ]
  })

  tags = var.tags
}

resource "aws_iam_role_policy" "replication" {
  count = length(var.replication_rules) > 0 ? 1 : 0

  name = "${var.bucket_name}-replication"
  role = aws_iam_role.replication[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      [
        {
          Sid    = "ReadSourceBucket"
          Effect = "Allow"
          Action = [
            "s3:GetReplicationConfiguration",
            "s3:ListBucket",
            "s3:GetObjectVersionForReplication",
            "s3:GetObjectVersionAcl",
            "s3:GetObjectVersionTagging"
          ]
          Resource = [aws_s3_bucket.this.arn, "${aws_s3_bucket.this.arn}/*"]
        },
        {
          Sid    = "WriteDestinationBuckets"
          Effect = "Allow"
          Action = [
            "s3:ReplicateObject",
            "s3:ReplicateDelete",
            "s3:ReplicateTags",
            "s3:ObjectOwnerOverrideToBucketOwner"
          ]
          Resource = [for r in var.replication_rules : "${r.destination_bucket_arn}/*"]
        }
      ],
      # Decrypt source objects and encrypt them at the destination
      length([for r in var.replication_rules : r if r.destination_kms_key_arn != null]) > 0 ? [
        {
          Sid      = "UseKmsKeys"
          Effect   = "Allow"
          Action   = ["kms:Decrypt", "kms:Encrypt", "kms:GenerateDataKey"]
          Resource = compact(concat([var.kms_key_arn], [for r in var.replication_rules : r.destination_kms_key_arn]))
        }
      ] : []
    )
  })
}

resource "aws_s3_bucket_replication_configuration" "this" {
  count = length(var.replication_rules) > 0 ? 1 : 0

  bucket = aws_s3_bucket.this.id
  role   = aws_iam_role.replication[0].arn

  dynamic "rule" {
    for_each = var.replication_rules
    content {
      id       = rule.value.id
      status   = rule.value.enabled ? "Enabled" : "Disabled"
      priority = rule.key

      filter {
        prefix = rule.value.prefix
      }

      # Required whenever a filter is present
      delete_marker_replication {
        status = rule.value.replicate_delete_markers ? "Enabled" : "Disabled"
      }

      destination {
        bucket        = rule.value.destination_bucket_arn
        storage_class = rule.value.destination_storage_class
        account       = rule.value.destination_account_id

        dynamic "encryption_configuration" {
          for_each = rule.value.destination_kms_key_arn != null ? [1] : []
          content {
            replica_kms_key_id = rule.value.destination_kms_key_arn
          }
        }

        # Hands ownership to the destination account on cross-account setups
        dynamic "access_control_translation" {
          for_each = rule.value.destination_account_id != null ? [1] : []
          content {
            owner = "Destination"
          }
        }

        dynamic "replication_time" {
          for_each = rule.value.replication_time_minutes != null ? [1] : []
          content {
            status = "Enabled"
            time {
              minutes = rule.value.replication_time_minutes
            }
          }
        }

        dynamic "metrics" {
          for_each = rule.value.replication_time_minutes != null ? [1] : []
          content {
            status = "Enabled"
            event_threshold {
              minutes = rule.value.replication_time_minutes
            }
          }
        }
      }

      # Replicate objects encrypted with SSE-KMS as well
      dynamic "source_selection_criteria" {
        for_each = var.kms_key_arn != null ? [1] : []
        content {
          sse_kms_encrypted_objects {
            status = "Enabled"
          }
        }
      }
    }
  }

  depends_on = [aws_s3_bucket_versioning.this]
}
