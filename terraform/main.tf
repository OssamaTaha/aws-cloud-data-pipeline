terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.40"
    }
  }

  # For real AWS, use S3 backend:
  # backend "s3" {
  #   bucket = "my-terraform-state"
  #   key    = "aws-data-pipeline/terraform.tfstate"
  #   region = "us-east-1"
  # }
}

provider "aws" {
  region = var.aws_region

  # LocalStack endpoints (for local dev)
  access_key                  = var.use_localstack ? "test" : null
  secret_key                  = var.use_localstack ? "test" : null
  skip_credentials_validation = var.use_localstack
  skip_metadata_api_check     = var.use_localstack
  skip_requesting_account_id  = var.use_localstack

  dynamic "endpoints" {
    for_each = var.use_localstack ? [1] : []
    content {
      s3             = "http://localhost:4566"
      lambda         = "http://localhost:4566"
      glue           = "http://localhost:4566"
      iam            = "http://localhost:4566"
      stepfunctions  = "http://localhost:4566"
      cloudwatch     = "http://localhost:4566"
      sns            = "http://localhost:4566"
      athena         = "http://localhost:4566"
      sts            = "http://localhost:4566"
    }
  }
}
