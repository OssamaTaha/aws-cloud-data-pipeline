"""
Lambda: Data Validation
Validates processed data in S3 for quality checks.
"""
import json
import os
import logging
from datetime import datetime

import boto3

logger = logging.getLogger()
logger.setLevel(logging.INFO)

s3 = boto3.client("s3")
PROCESSED_BUCKET = os.environ.get("PROCESSED_BUCKET", "data-pipeline-dev-processed")


def lambda_handler(event, context):
    """Run data quality checks on processed data."""
    logger.info("Starting data validation...")

    checks = []

    # Check 1: Verify processed bucket has recent data
    try:
        response = s3.list_objects_v2(
            Bucket=PROCESSED_BUCKET,
            Prefix="orders/",
            MaxKeys=10,
        )
        obj_count = response.get("KeyCount", 0)
        checks.append({
            "check": "processed_orders_exist",
            "status": "PASS" if obj_count > 0 else "FAIL",
            "detail": f"{obj_count} objects found",
        })
    except Exception as e:
        checks.append({"check": "processed_orders_exist", "status": "FAIL", "detail": str(e)})

    # Check 2: Verify exchange rates data
    try:
        response = s3.list_objects_v2(
            Bucket=PROCESSED_BUCKET,
            Prefix="exchange_rates/",
            MaxKeys=10,
        )
        obj_count = response.get("KeyCount", 0)
        checks.append({
            "check": "processed_exchange_rates_exist",
            "status": "PASS" if obj_count > 0 else "FAIL",
            "detail": f"{obj_count} objects found",
        })
    except Exception as e:
        checks.append({"check": "processed_exchange_rates_exist", "status": "FAIL", "detail": str(e)})

    # Check 3: Row count validation (sample a file)
    try:
        response = s3.list_objects_v2(Bucket=PROCESSED_BUCKET, Prefix="orders/", MaxKeys=1)
        if "Contents" in response:
            obj = s3.get_object(Bucket=PROCESSED_BUCKET, Key=response["Contents"][0]["Key"])
            content = obj["Body"].read().decode("utf-8")
            row_count = len(content.strip().split("\n")) - 1  # minus header
            checks.append({
                "check": "orders_row_count",
                "status": "PASS" if row_count > 0 else "WARN",
                "detail": f"{row_count} rows in sample file",
            })
    except Exception as e:
        checks.append({"check": "orders_row_count", "status": "WARN", "detail": str(e)})

    # Summary
    passed = sum(1 for c in checks if c["status"] == "PASS")
    total = len(checks)
    logger.info(f"Validation complete: {passed}/{total} checks passed")

    return {
        "statusCode": 200,
        "body": json.dumps({
            "message": f"Validation: {passed}/{total} passed",
            "checks": checks,
            "all_passed": passed == total,
        }),
    }
