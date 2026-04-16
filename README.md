# AWS Cloud Data Pipeline — Serverless ETL with IaC

Production-grade serverless data pipeline on AWS, built with Terraform IaC, demonstrating S3 data lake architecture, Glue ETL, Athena queries, Lambda triggers, and Step Functions orchestration. Runs locally via LocalStack.

## Architecture

```
Sources (API, CSV) → S3 Raw → Lambda/Crawler → Glue ETL → S3 Processed → Glue ETL → S3 Curated → Athena
                                      │                                                              │
                                      └── Step Functions orchestrates end-to-end ────────────────────┘
```

## Quick Start (LocalStack — no AWS needed)

```bash
git clone https://github.com/OssamaTaha/aws-cloud-data-pipeline.git
cd aws-cloud-data-pipeline
chmod +x scripts/setup.sh
./scripts/setup.sh
```

This starts LocalStack, deploys all Terraform resources, uploads sample data, and configures the pipeline.

## Quick Start (Real AWS)

```bash
cd terraform
terraform init
terraform apply -var-file=environments/prod.tfvars
```

## What's Inside

**Terraform IaC (8 resource types):**
- 4 S3 buckets (raw/processed/curated/scripts) with lifecycle policies + encryption
- 2 Glue Crawlers + 3 Glue ETL Jobs (PySpark)
- 3 Lambda functions (ingestion, validation, crawler trigger)
- Step Functions state machine (6-step pipeline)
- IAM roles with least-privilege access
- CloudWatch dashboard + alarms + SNS alerts

**Data Lake (3 zones):**
- Raw: Landing zone, immutable, partitioned by date
- Processed: Cleaned, validated, Parquet format
- Curated: Analytics-ready, join results

**Glue ETL Jobs:**
- `clean_orders` — dedup, type cast, partition by date
- `clean_exchange_rates` — flatten JSON, normalize rates
- `join_analytics` — aggregate daily sales + product performance

**Lambda Functions:**
- `ingestion` — fetch exchange rates from API → S3 (scheduled daily)
- `validation` — data quality checks on processed layer
- `trigger_crawler` — S3 event → Glue Crawler trigger

## Cost Optimization

| Zone | Standard | IA (30-90d) | Glacier (90-365d) |
|------|----------|-------------|-------------------|
| Raw | Active | ✓ | ✓ |
| Processed | Active | ✓ | ✓ |
| Curated | Active | — | ✓ |

Estimated monthly cost (real AWS, moderate usage): **$15-30**

## Tech Stack

| Component | Technology |
|-----------|-----------|
| Cloud | AWS (S3, Glue, Athena, Lambda, Step Functions, CloudWatch) |
| IaC | Terraform |
| Local Dev | LocalStack + Docker |
| ETL | PySpark (AWS Glue) |
| Testing | pytest + moto |

## License

MIT — Built by [Ossama Taha](https://github.com/OssamaTaha)
