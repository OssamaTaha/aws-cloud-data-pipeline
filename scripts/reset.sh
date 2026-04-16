#!/bin/bash
set -e

echo "======================================"
echo "  AWS Data Pipeline — Cleanup"
echo "======================================"

read -p "This will destroy all LocalStack data. Continue? (y/N) " confirm
if [[ "$confirm" != "y" && "$confirm" != "Y" ]]; then
    echo "Aborted."
    exit 0
fi

cd terraform
terraform destroy -auto-approve -var-file=environments/dev.tfvars
cd ..

docker compose down -v
echo "Cleanup complete."
