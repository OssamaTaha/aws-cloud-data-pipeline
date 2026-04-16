"""
Lambda: API Ingestion
Fetches exchange rates from open.er-api.com and writes to S3 raw bucket.
"""
import json
import os
import logging
from datetime import datetime

import boto3
import requests

logger = logging.getLogger()
logger.setLevel(logging.INFO)

s3 = boto3.client("s3")
RAW_BUCKET = os.environ.get("RAW_BUCKET", "data-pipeline-dev-raw")


def lambda_handler(event, context):
    """Fetch exchange rates and upload to S3."""
    logger.info("Starting API ingestion...")

    base_currencies = ["USD", "EUR", "EGP"]
    timestamp = datetime.utcnow().strftime("%Y-%m-%dT%H-%M-%S")
    results = []

    for base in base_currencies:
        try:
            url = f"https://open.er-api.com/v6/latest/{base}"
            response = requests.get(url, timeout=30)
            response.raise_for_status()
            data = response.json()

            # Write to S3 with date partitioning
            date_str = datetime.utcnow().strftime("%Y-%m-%d")
            key = f"exchange_rates/base={base}/date={date_str}/{timestamp}.json"

            s3.put_object(
                Bucket=RAW_BUCKET,
                Key=key,
                Body=json.dumps(data, default=str),
                ContentType="application/json",
            )

            rate_count = len(data.get("rates", {}))
            logger.info(f"Uploaded {rate_count} rates for {base} → s3://{RAW_BUCKET}/{key}")
            results.append({"base": base, "rates": rate_count, "key": key})

        except Exception as e:
            logger.error(f"Failed to fetch {base}: {e}")
            results.append({"base": base, "error": str(e)})

    return {
        "statusCode": 200,
        "body": json.dumps({
            "message": "Ingestion complete",
            "results": results,
            "timestamp": timestamp,
        }),
    }
