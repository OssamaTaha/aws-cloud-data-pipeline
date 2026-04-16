"""
AWS Cloud Data Pipeline — Analytics Dashboard (Demo Mode)
Deployed on Streamlit Community Cloud

Source: https://github.com/OssamaTaha/aws-cloud-data-pipeline
Full pipeline runs via LocalStack + Terraform locally — this dashboard shows
the analytics layer with simulated data for portfolio demonstration.
"""
import streamlit as st
import pandas as pd
import random
from datetime import datetime, timedelta

st.set_page_config(page_title="AWS Data Pipeline", page_icon="☁️", layout="wide")

st.title("AWS Cloud Data Pipeline")
st.caption("Serverless ETL with S3, Glue, Athena, Lambda & Terraform")
st.caption("[GitHub Repository](https://github.com/OssamaTaha/aws-cloud-data-pipeline)")

st.info(
    "**Demo Mode** — This dashboard shows the analytics layer for the AWS Data Pipeline project. "
    "The full stack runs via `docker compose up` + `terraform apply`. Data shown is simulated.",
    icon="ℹ️",
)


@st.cache_data
def generate_data():
    random.seed(42)
    now = datetime.utcnow()

    # Daily sales (last 90 days)
    daily = []
    for i in range(90):
        d = now - timedelta(days=i)
        daily.append({
            "Date": d.strftime("%Y-%m-%d"),
            "Orders": random.randint(50, 300),
            "Revenue": round(random.uniform(5000, 30000), 2),
            "Items": random.randint(100, 800),
        })
    daily_df = pd.DataFrame(daily).sort_values("Date")

    # Exchange rates
    bases = ["USD", "EUR", "EGP"]
    targets = {"USD": ["EUR", "GBP", "EGP", "AED", "SAR"], "EUR": ["USD", "GBP"], "EGP": ["USD", "EUR"]}
    rates = []
    for base in bases:
        for target in targets[base]:
            rates.append({
                "Base": base, "Target": target,
                "Rate": round(random.uniform(0.5, 35), 4),
                "Change %": round(random.uniform(-3, 3), 2),
            })
    rates_df = pd.DataFrame(rates)

    # S3 bucket stats
    buckets = [
        {"Bucket": "data-pipeline-dev-raw", "Size": "2.4 GB", "Objects": 15420, "Layer": "Raw"},
        {"Bucket": "data-pipeline-dev-processed", "Size": "890 MB", "Objects": 8230, "Layer": "Processed"},
        {"Bucket": "data-pipeline-dev-curated", "Size": "120 MB", "Objects": 450, "Layer": "Curated"},
        {"Bucket": "data-pipeline-dev-scripts", "Size": "12 KB", "Objects": 5, "Layer": "Scripts"},
    ]

    # Glue job runs
    jobs = [
        {"Job": "clean-orders", "Status": "SUCCEEDED", "Duration": "4m 23s", "Records": 10000},
        {"Job": "clean-exchange-rates", "Status": "SUCCEEDED", "Duration": "1m 45s", "Records": 5400},
        {"Job": "join-analytics", "Status": "SUCCEEDED", "Duration": "3m 12s", "Records": 15400},
    ]

    # Lambda metrics
    lambdas = [
        {"Function": "ingestion", "Invocations": 1440, "Errors": 2, "Avg Duration": "3.2s", "Cost": "$0.42"},
        {"Function": "validation", "Invocations": 840, "Errors": 0, "Avg Duration": "1.1s", "Cost": "$0.08"},
        {"Function": "trigger-crawler", "Invocations": 2100, "Errors": 5, "Avg Duration": "0.3s", "Cost": "$0.05"},
    ]

    # Infrastructure (Terraform resources)
    tf_resources = [
        {"Resource": "S3 Buckets", "Count": 4, "Module": "s3.tf"},
        {"Resource": "Glue Crawlers", "Count": 2, "Module": "glue.tf"},
        {"Resource": "Glue Jobs", "Count": 3, "Module": "glue.tf"},
        {"Resource": "Lambda Functions", "Count": 3, "Module": "lambda.tf"},
        {"Resource": "IAM Roles", "Count": 3, "Module": "iam.tf"},
        {"Resource": "CloudWatch Alarms", "Count": 2, "Module": "cloudwatch.tf"},
        {"Resource": "Step Functions", "Count": 1, "Module": "step_functions.tf"},
        {"Resource": "SNS Topics", "Count": 1, "Module": "cloudwatch.tf"},
    ]

    return daily_df, rates_df, buckets, jobs, lambdas, tf_resources


daily_df, rates_df, buckets, jobs, lambdas, tf_resources = generate_data()

# ── Sidebar ──
page = st.sidebar.radio("Navigation",
    ["Overview", "S3 Data Lake", "Glue Jobs", "Lambda", "Athena Queries", "Infrastructure"])

if page == "Overview":
    st.header("Pipeline Overview")

    col1, col2, col3, col4 = st.columns(4)
    col1.metric("Total Orders", "92,340")
    col2.metric("S3 Storage", "3.4 GB")
    col3.metric("Glue Jobs", "3")
    col4.metric("Lambda Invocations", "4,380/mo")

    st.divider()
    st.subheader("Data Lake Architecture")
    st.markdown("""
    ```
    Sources (API, CSV, Streaming)
         │
         ▼
    ┌─ S3 Raw Zone ──────────────────────────────┐
    │  exchange_rates/base=USD/date=2026-04-16/  │
    │  orders/date=2026-04-16/                   │
    └──────────────────────┬─────────────────────┘
                           │ S3 Event → Lambda → Glue Crawler
                           ▼
    ┌─ S3 Processed Zone ────────────────────────┐
    │  Cleaned, validated, partitioned Parquet   │
    └──────────────────────┬─────────────────────┘
                           │ Glue ETL (PySpark)
                           ▼
    ┌─ S3 Curated Zone ─────────────────────────┐
    │  Analytics-ready: daily_sales, products   │
    │  Queryable via Athena (serverless SQL)    │
    └───────────────────────────────────────────┘
    ```
    """)

    st.divider()
    st.subheader("Daily Revenue (Last 90 Days)")
    st.line_chart(daily_df.set_index("Date")["Revenue"])

elif page == "S3 Data Lake":
    st.header("S3 Data Lake — Zone Architecture")
    st.dataframe(pd.DataFrame(buckets), use_container_width=True, hide_index=True)

    st.subheader("Lifecycle Policies")
    st.markdown("""
    | Zone | Transition to IA | Transition to Glacier |
    |------|------------------|-----------------------|
    | Raw | 30 days | 90 days |
    | Processed | 90 days | 180 days |
    | Curated | — | 365 days |

    **Security**: All buckets have SSE-S3 encryption, public access blocked.
    """)

elif page == "Glue Jobs":
    st.header("AWS Glue ETL Jobs")
    st.dataframe(pd.DataFrame(jobs), use_container_width=True, hide_index=True)

    st.subheader("Job Details")
    for job in jobs:
        st.markdown(f"**{job['Job']}** — {job['Status']} ({job['Duration']}, {job['Records']:,} records)")

elif page == "Lambda":
    st.header("Lambda Functions")
    st.dataframe(pd.DataFrame(lambdas), use_container_width=True, hide_index=True)

    st.subheader("Triggers")
    st.markdown("""
    - **ingestion**: CloudWatch scheduled (daily 06:00 UTC)
    - **validation**: Step Functions (after ETL)
    - **trigger-crawler**: S3 event (on new object in raw/orders/)
    """)

elif page == "Athena Queries":
    st.header("Athena — Serverless SQL on S3")
    st.code("""
-- Daily sales summary
SELECT order_date, COUNT(*) as orders, SUM(quantity) as items
FROM "catalog"."processed_orders"
WHERE order_date >= DATE_ADD('day', -30, CURRENT_DATE)
GROUP BY order_date ORDER BY order_date DESC;
    """, language="sql")

    st.code("""
-- Exchange rate trends with change %
SELECT base_currency, target_currency, rate,
    ROUND((rate - LAG(rate) OVER (...)) / LAG(rate) OVER (...) * 100, 4) as change_pct
FROM "catalog"."processed_exchange_rates"
WHERE base_currency = 'USD';
    """, language="sql")

elif page == "Infrastructure":
    st.header("Terraform Infrastructure")
    st.dataframe(pd.DataFrame(tf_resources), use_container_width=True, hide_index=True)

    st.subheader("Deploy")
    st.code("""
# Local (LocalStack)
docker compose up -d
cd terraform && terraform init && terraform apply -var-file=environments/dev.tfvars

# Real AWS
cd terraform && terraform init && terraform apply -var-file=environments/prod.tfvars
    """, language="bash")

st.divider()
st.caption("Built by Ossama Taha | [GitHub](https://github.com/OssamaTaha) | Tech: AWS, Terraform, LocalStack, Glue, Athena, Lambda, Python")
