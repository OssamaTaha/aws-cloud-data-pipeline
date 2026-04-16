"""
Glue ETL Job: Join Analytics (Curated Layer)
Joins processed orders with products/customers for the analytics layer.
"""
import sys
from awsglue.transforms import *
from awsglue.utils import getResolvedOptions
from awsglue.context import GlueContext
from awsglue.job import Job
from pyspark.context import SparkContext

sc = SparkContext()
glueContext = GlueContext(sc)
spark = glueContext.spark_session
job = Job(glueContext)

args = getResolvedOptions(sys.argv, [
    'JOB_NAME', '--PROCESSED_PATH', '--TARGET_PATH', '--CATALOG_DATABASE'
])
job.init(args['JOB_NAME'], args)

logger = glueContext.get_logger()

# Read from Glue Data Catalog (processed tables)
db = args['--CATALOG_DATABASE']

orders = glueContext.create_dynamic_frame.from_catalog(
    database=db, table_name="processed_orders"
).toDF()

logger.info(f"Orders count: {orders.count()}")

# Aggregate daily sales
from pyspark.sql.functions import sum, avg, countDistinct, col, current_timestamp

daily_sales = (
    orders
    .filter(col("status") == "completed")
    .groupBy("order_date")
    .agg(
        countDistinct("order_id").alias("total_orders"),
        sum("quantity").alias("total_items"),
        avg("discount_pct").alias("avg_discount"),
    )
    .withColumn("calculated_at", current_timestamp())
)

# Write to curated layer
daily_sales.write \
    .mode("overwrite") \
    .partitionBy("order_date") \
    .parquet(f"{args['--TARGET_PATH']}daily_sales/")

logger.info(f"Wrote daily sales to curated layer")

# Product performance
product_perf = (
    orders
    .filter(col("status") == "completed")
    .groupBy("product_id")
    .agg(
        countDistinct("order_id").alias("total_orders"),
        sum("quantity").alias("total_units"),
    )
    .withColumn("calculated_at", current_timestamp())
)

product_perf.write \
    .mode("overwrite") \
    .parquet(f"{args['--TARGET_PATH']}product_performance/")

logger.info("Wrote product performance to curated layer")

job.commit()
