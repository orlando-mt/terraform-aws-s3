# terraform-aws-s3

Terraform module to create an S3 bucket with secure defaults, lifecycle rules, notifications and the policy patterns needed for object storage or CloudFront-backed static sites.

## Design

**One module for the whole bucket.** Versioning, encryption, lifecycle, logging, CORS, notifications and policy are not separate services — they are sub-resources (`aws_s3_bucket_versioning`, `aws_s3_bucket_lifecycle_configuration`, and so on) that all attach to the same bucket. Splitting them across modules would mean passing the bucket id around and managing ordering by hand for no benefit.

**One bucket per module call.** Lifecycle rules, notifications and policy statements are already nested lists; wrapping them in a map of buckets would make the interface unreadable. Call the module once per bucket.

**The VPC endpoint is not created here.** An S3 Gateway endpoint is a per-VPC resource — one serves every bucket in the region — so it belongs to [terraform-aws-vpc-endpoint](https://github.com/orlando-mt/terraform-aws-vpc-endpoint). What this module adds is the other half of that pattern: `allowed_vpc_endpoint_ids` writes an `aws:SourceVpce` condition into the bucket policy, so the bucket only answers requests arriving through those endpoints.

## Features

- **Secure by default**: public access blocked, ACLs disabled (`BucketOwnerEnforced`), versioning on, encryption on, and a policy that always denies non-TLS requests
- Encryption with SSE-S3 or SSE-KMS, with **S3 Bucket Keys enabled** to cut KMS request costs on read-heavy buckets
- Lifecycle rules with storage class transitions, expiration, noncurrent version handling and **incomplete multipart upload cleanup** (billed storage that never appears in the console)
- Optional Object Lock (WORM) for compliance retention
- **Cross-region and cross-account replication** with the replication role created in-module, KMS re-encryption, ownership override and optional Replication Time Control
- Access logging, CORS and static website configuration
- Event notifications to SQS, SNS and Lambda with prefix and suffix filters
- Policy helpers for the two common cases: CloudFront Origin Access Control read access, and VPC endpoint restriction

## Usage

### Object storage

```hcl
module "data_bucket" {
  source = "github.com/orlando-mt/terraform-aws-s3?ref=v1.0.0"

  bucket_name = "my-app-data-123456789012"
  kms_key_arn = module.kms.key_arns["s3"]

  lifecycle_rules = [
    {
      id     = "archive"
      prefix = "uploads/"
      transitions = [
        { days = 30, storage_class = "STANDARD_IA" },
        { days = 90, storage_class = "GLACIER_IR" }
      ]
      noncurrent_version_expiration_days = 90
    }
  ]

  sqs_notifications = {
    ingest = {
      arn    = module.sqs.queue_arns["jobs"]
      events = ["s3:ObjectCreated:*"]
    }
  }
}
```

### Static website behind CloudFront

Keep the bucket private and let CloudFront read it through Origin Access Control:

```hcl
module "site_bucket" {
  source = "github.com/orlando-mt/terraform-aws-s3?ref=v1.0.0"

  bucket_name                 = "my-site-123456789012"
  cloudfront_distribution_arn = module.cloudfront.distribution_arn
}
```

> **Replication requires versioning on both ends** and does not copy objects that existed before the rule was created — use S3 Batch Replication for the backlog. Replication doubles storage cost, so it is off by default.

> **Do not use `website_enabled` for a public site.** The S3 website endpoint serves plain HTTP with no TLS and requires making the bucket public. It exists for legacy setups and for redirect-only buckets. A private bucket plus CloudFront with OAC gives you HTTPS, caching and a custom domain.

> **Circular reference:** the bucket policy needs the distribution ARN and the distribution needs the bucket domain. Terraform resolves this fine because the CloudFront module only consumes the bucket's domain name, which is known at plan time — declare the bucket first, then the distribution, then feed the ARN back.

## Examples

- [Complete](./examples/complete)

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| terraform | >= 1.9.0 |
| aws | >= 5.0 |

## Resources

| Name | Type |
|------|------|
| aws_s3_bucket.this | resource |
| aws_s3_bucket_public_access_block.this | resource |
| aws_s3_bucket_ownership_controls.this | resource |
| aws_s3_bucket_versioning.this | resource |
| aws_s3_bucket_server_side_encryption_configuration.this | resource |
| aws_s3_bucket_lifecycle_configuration.this | resource |
| aws_s3_bucket_object_lock_configuration.this | resource |
| aws_s3_bucket_logging.this | resource |
| aws_s3_bucket_cors_configuration.this | resource |
| aws_s3_bucket_website_configuration.this | resource |
| aws_s3_bucket_notification.this | resource |
| aws_s3_bucket_policy.this | resource |
| aws_s3_bucket_replication_configuration.this | resource |
| aws_iam_role.replication | resource |
| aws_iam_role_policy.replication | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| bucket_name | Globally unique bucket name | `string` | n/a | yes |
| force_destroy | Destroy a non-empty bucket | `bool` | `false` | no |
| block_public_access | Block all public access | `bool` | `true` | no |
| object_ownership | ACL behaviour | `string` | `"BucketOwnerEnforced"` | no |
| versioning_enabled | Enable versioning | `bool` | `true` | no |
| kms_key_arn | SSE-KMS key | `string` | `null` (SSE-S3) | no |
| bucket_key_enabled | S3 Bucket Keys with SSE-KMS | `bool` | `true` | no |
| lifecycle_rules | Lifecycle rules | `list(object)` | `[]` | no |
| object_lock_mode / object_lock_retention_days | WORM retention | `string` / `number` | `null` / `30` | no |
| logging_target_bucket / logging_target_prefix | Access logging | `string` | `null` | no |
| cors_rules | CORS rules | `list(object)` | `[]` | no |
| website_enabled / website_index_document / website_error_document | Website endpoint | `bool` / `string` | `false` / `index.html` / `null` | no |
| cloudfront_distribution_arn | Grant OAC read access | `string` | `null` | no |
| allowed_vpc_endpoint_ids | Restrict access to VPC endpoints | `list(string)` | `[]` | no |
| policy_statements | Extra policy statements | `list(object)` | `[]` | no |
| replication_rules | Replication rules | `list(object)` | `[]` | no |
| replication_role_name | Replication role name | `string` | `null` (derived) | no |
| sqs_notifications / sns_notifications / lambda_notifications | Event notifications | `map(object)` | `{}` | no |
| tags | Tags for the bucket | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| bucket_id / bucket_arn | Bucket identity |
| bucket_domain_name / bucket_regional_domain_name | Origin domains |
| bucket_region / hosted_zone_id | Placement |
| website_endpoint / website_domain | Website endpoint details |
| replication_role_arn | Replication role |
<!-- END_TF_DOCS -->

## License

MIT. See [LICENSE](./LICENSE).
