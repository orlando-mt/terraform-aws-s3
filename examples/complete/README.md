# Complete example

Creates an object storage bucket with:

- Public access blocked, ACLs disabled, versioning and encryption on
- A lifecycle rule tiering `uploads/` to Standard-IA then Glacier IR,
  expiring objects after a year and cleaning up old versions and failed
  multipart uploads
- An SQS notification on new objects under `uploads/`

The bucket policy always denies non-TLS requests. Uncomment
`allowed_vpc_endpoint_ids` in [`terraform.tfvars`](./terraform.tfvars) to
make the bucket reachable only through a VPC Gateway endpoint.

## Usage

```bash
terraform init
terraform plan
terraform apply
```

Bucket names are globally unique — change `bucket_name` before applying.

## Static website

For a static site, do not enable `website_enabled`: that endpoint is HTTP
only. Keep the bucket private and put
[terraform-aws-cloudfront](https://github.com/orlando-mt/terraform-aws-cloudfront)
in front with Origin Access Control, then pass the distribution ARN back as
`cloudfront_distribution_arn`.
