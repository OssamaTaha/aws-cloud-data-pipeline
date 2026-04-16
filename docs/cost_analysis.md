# Cost Analysis — AWS Cloud Data Pipeline

## Estimated Monthly Costs (Moderate Usage)

| Service | Usage | Est. Cost |
|---------|-------|-----------|
| S3 (Standard) | 5 GB | $0.12 |
| S3 (IA) | 20 GB | $0.26 |
| S3 (Glacier) | 50 GB | $0.20 |
| S3 Requests | 100K PUT/GET | $0.05 |
| Glue (DPU-hours) | 20 hrs/mo | $0.80 |
| Athena | 10 GB scanned | $0.05 |
| Lambda | 5K invocations | $0.01 |
| Step Functions | 500 transitions | $0.01 |
| CloudWatch | Logs + metrics | $0.50 |
| **Total** | | **~$2.00/mo** |

## Cost Optimization Strategies

1. **Lifecycle Policies**: Auto-transition to cheaper storage classes
2. **Parquet Format**: 5-10x compression vs CSV, reduces S3 + Athena costs
3. **Partitioning**: Date-partitioned data reduces Athena scan volume
4. **Glue Bookmarking**: Only process new data, skip re-processing
5. **Reserved Capacity**: For predictable workloads, use S3 Intelligent-Tiering

## Cost Monitoring

CloudWatch alarms configured to alert when daily spend exceeds $5.
