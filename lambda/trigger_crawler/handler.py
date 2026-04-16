"""
Lambda: Trigger Glue Crawler
Triggered by S3 events, starts the Glue Crawler to discover new data schemas.
"""
import json
import os
import logging
import time

import boto3

logger = logging.getLogger()
logger.setLevel(logging.INFO)

glue = boto3.client("glue")
CRAWLER_NAME = os.environ.get("CRAWLER_NAME", "data-pipeline-dev-raw-crawler")


def lambda_handler(event, context):
    """Trigger Glue Crawler when new data lands in S3."""
    logger.info(f"S3 event received: {json.dumps(event)[:500]}")

    # Extract S3 details from event
    for record in event.get("Records", []):
        s3_info = record.get("s3", {})
        bucket = s3_info.get("bucket", {}).get("name", "unknown")
        key = s3_info.get("object", {}).get("key", "unknown")
        logger.info(f"New object: s3://{bucket}/{key}")

    # Check crawler state
    try:
        response = glue.get_crawler(Name=CRAWLER_NAME)
        state = response["Crawler"]["State"]

        if state == "RUNNING":
            logger.info(f"Crawler {CRAWLER_NAME} is already running, skipping")
            return {"statusCode": 200, "body": "Crawler already running"}

        # Start the crawler
        glue.start_crawler(Name=CRAWLER_NAME)
        logger.info(f"Started crawler: {CRAWLER_NAME}")

        return {
            "statusCode": 200,
            "body": json.dumps({
                "message": f"Crawler {CRAWLER_NAME} started",
                "crawler": CRAWLER_NAME,
            }),
        }

    except Exception as e:
        logger.error(f"Failed to start crawler: {e}")
        return {
            "statusCode": 500,
            "body": json.dumps({"error": str(e)}),
        }
