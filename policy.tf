data "aws_caller_identity" "current" {}

# ---------------------------------------------------------------------------
# Bucket policy.
#
# Always denies non-TLS requests. Optionally grants read access to a
# CloudFront distribution through Origin Access Control, and restricts all
# access to a set of VPC endpoints.
# ---------------------------------------------------------------------------

data "aws_iam_policy_document" "this" {
  # Reject anything not using HTTPS
  statement {
    sid    = "DenyInsecureTransport"
    effect = "Deny"

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    actions   = ["s3:*"]
    resources = [aws_s3_bucket.this.arn, "${aws_s3_bucket.this.arn}/*"]

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }

  # Restrict every request to the given VPC endpoints. Pairs with the Gateway
  # endpoint created by terraform-aws-vpc-endpoint: with this in place the
  # bucket is unreachable from the public internet, even with valid
  # credentials.
  dynamic "statement" {
    for_each = length(var.allowed_vpc_endpoint_ids) > 0 ? [1] : []
    content {
      sid    = "DenyAccessOutsideVpcEndpoints"
      effect = "Deny"

      principals {
        type        = "*"
        identifiers = ["*"]
      }

      actions   = ["s3:*"]
      resources = [aws_s3_bucket.this.arn, "${aws_s3_bucket.this.arn}/*"]

      condition {
        test     = "StringNotEquals"
        variable = "aws:SourceVpce"
        values   = var.allowed_vpc_endpoint_ids
      }
    }
  }

  # Read access for a CloudFront distribution using Origin Access Control
  dynamic "statement" {
    for_each = var.cloudfront_distribution_arn != null ? [1] : []
    content {
      sid    = "AllowCloudFrontServicePrincipalRead"
      effect = "Allow"

      principals {
        type        = "Service"
        identifiers = ["cloudfront.amazonaws.com"]
      }

      actions   = ["s3:GetObject"]
      resources = ["${aws_s3_bucket.this.arn}/*"]

      condition {
        test     = "StringEquals"
        variable = "AWS:SourceArn"
        values   = [var.cloudfront_distribution_arn]
      }
    }
  }

  # Extra statements supplied by the caller
  dynamic "statement" {
    for_each = var.policy_statements
    content {
      sid       = statement.value.sid
      effect    = statement.value.effect
      actions   = statement.value.actions
      resources = coalesce(statement.value.resources, ["${aws_s3_bucket.this.arn}/*"])

      dynamic "principals" {
        for_each = statement.value.principals
        content {
          type        = principals.value.type
          identifiers = principals.value.identifiers
        }
      }

      dynamic "condition" {
        for_each = statement.value.conditions
        content {
          test     = condition.value.test
          variable = condition.value.variable
          values   = condition.value.values
        }
      }
    }
  }
}

resource "aws_s3_bucket_policy" "this" {
  bucket = aws_s3_bucket.this.id
  policy = data.aws_iam_policy_document.this.json

  # The policy denies public access, so the public access block must be in
  # place first to avoid a window where the bucket is unprotected.
  depends_on = [aws_s3_bucket_public_access_block.this]
}
