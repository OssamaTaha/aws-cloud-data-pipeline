# AWS Cloud Data Pipeline — Architecture

## Overview

This project implements a serverless data pipeline on AWS using the S3 data lake pattern with Glue ETL, Athena queries, and Step Functions orchestration. Infrastructure is fully defined in Terraform and runs locally via LocalStack.

## Data Flow

```
API/CSV → Lambda (ingestion) → S3 Raw → Glue Crawler → Glue ETL → S3 Processed → Glue Crawler → Glue ETL → S3 Curated → Athena → Dashboard
```

## S3 Data Lake Zones

| Zone | Purpose | Format | Retention |
|------|---------|--------|-----------|
| Raw | Immutable landing | Original (JSON/CSV) | 30d → IA → 90d → Glacier |
| Processed | Cleaned, validated | Parquet (partitioned) | 90d → IA → 180d → Glacier |
| Curated | Analytics-ready | Parquet (partitioned) | 365d → Glacier |

## Security

- All S3 buckets: SSE-S3 encryption, public access blocked
- IAM: Least-privilege roles per service (Glue, Lambda, Step Functions)
- No hardcoded credentials — environment variables + IAM roles
