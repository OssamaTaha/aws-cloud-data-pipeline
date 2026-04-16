#!/bin/bash
# Bootstrap: Upload Glue ETL scripts to S3
set -e

SCRIPTS_DIR="$(dirname "$0")/../etl_jobs"
BUCKET="${1:-data-pipeline-dev-scripts}"

echo "Uploading Glue scripts to s3://${BUCKET}/scripts/"

aws s3 cp "${SCRIPTS_DIR}/clean_orders.py" "s3://${BUCKET}/scripts/clean_orders.py"
aws s3 cp "${SCRIPTS_DIR}/clean_exchange_rates.py" "s3://${BUCKET}/scripts/clean_exchange_rates.py"
aws s3 cp "${SCRIPTS_DIR}/join_analytics.py" "s3://${BUCKET}/scripts/join_analytics.py"

echo "Done! Scripts uploaded."
