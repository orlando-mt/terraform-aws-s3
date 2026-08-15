# Changelog

## [1.0.0] - 2026-08-14

### Added
- Initial release: S3 bucket with public access blocked, ACLs disabled,
  versioning and encryption enabled by default
- Bucket policy always denying non-TLS requests, with optional CloudFront
  OAC read access, VPC endpoint restriction and custom statements
- Lifecycle rules with transitions, expiration, noncurrent versions and
  incomplete multipart upload cleanup
- Cross-region and cross-account replication with an in-module role,
  KMS re-encryption and optional Replication Time Control
- Optional Object Lock, access logging, CORS, static website
  configuration and event notifications to SQS, SNS and Lambda
