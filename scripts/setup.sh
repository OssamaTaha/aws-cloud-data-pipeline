#!/bin/bash
set -e

echo "======================================"
echo "  AWS Data Pipeline — Full Setup"
echo "======================================"

# Start LocalStack
echo "Starting LocalStack..."
docker compose up -d
sleep 15

# Wait for LocalStack to be healthy
echo "Waiting for LocalStack..."
until curl -s http://localhost:4566/_localstack/health | grep -q '"s3": "available"'; do
    sleep 5
done
echo "LocalStack is ready!"

# Initialize Terraform
echo "Initializing Terraform..."
cd terraform
terraform init
terraform apply -auto-approve -var-file=environments/dev.tfvars
cd ..

# Upload Glue scripts
echo "Uploading Glue scripts..."
chmod +x glue/scripts/bootstrap.sh
./glue/scripts/bootstrap.sh data-pipeline-dev-scripts

# Upload sample data
echo "Uploading sample data..."
aws --endpoint-url=http://localhost:4566 s3 cp data/sample_orders.csv s3://data-pipeline-dev-raw/orders/date=2026-04-16/sample.csv
aws --endpoint-url=http://localhost:4566 s3 cp data/sample_exchange_rates.json s3://data-pipeline-dev-raw/exchange_rates/base=USD/date=2026-04-16/sample.json

echo ""
echo "======================================"
echo "  Setup Complete!"
echo "======================================"
echo "  LocalStack: http://localhost:4566"
echo "  AWS CLI: aws --endpoint-url=http://localhost:4566 s3 ls"
echo "  Dashboard: streamlit run dashboard/app.py"
echo ""
