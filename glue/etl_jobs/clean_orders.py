"""
Glue ETL Job: Clean Orders
Reads raw order data from S3, cleans it, and writes to processed layer.
"""
import sys
from awsglue.transforms import *
from awsglue.utils import getResolvedOptions
from awsglue.context import GlueContext
from awsglue.job import Job
from pyspark.context import SparkContext

# Initialize Glue context
sc = SparkContext()
glueContext = GlueContext(sc)
spark = glueContext.spark_session
job = Job(glueContext)

# Get job parameters
args = getResolvedOptions(sys.argv, [
    'JOB_NAME', '--SOURCE_PATH', '--TARGET_PATH', '--CATALOG_DATABASE'
])
job.init(args['JOB_NAME'], args)

logger = glueContext.get_logger()

# Read raw data from S3
logger.info(f"Reading raw orders from {args['--SOURCE_PATH']}")
raw_df = spark.read.option("header", "true").option("inferSchema", "true").csv(args['--SOURCE_PATH'])

logger.info(f"Raw records: {raw_df.count()}")

# Transformations
from pyspark.sql.functions import col, lower, trim, current_timestamp, to_date

cleaned_df = (
    raw_df
    # Standardize column names
    .withColumnRenamed("order_id", "order_id")
    .withColumnRenamed("customer_id", "customer_id")
    .withColumnRenamed("product_id", "product_id")
    # Clean and cast
    .withColumn("order_date", to_date(col("order_date")))
    .withColumn("quantity", col("quantity").cast("integer"))
    .withColumn("discount_pct", col("discount_pct").cast("decimal(5,2)"))
    .withColumn("status", lower(trim(col("status"))))
    # Remove duplicates
    .dropDuplicates(["order_id"])
    # Filter out invalid records
    .filter(col("quantity") > 0)
    .filter(col("order_id").isNotNull())
    # Add metadata
    .withColumn("processed_at", current_timestamp())
    .withColumn("source_file", col("_metadata.file_path"))
)

# Partition by date for query performance
logger.info(f"Cleaned records: {cleaned_df.count()}")

# Write to processed layer
cleaned_df.write \
    .mode("overwrite") \
    .partitionBy("order_date") \
    .parquet(args['--TARGET_PATH'])

logger.info(f"Wrote cleaned data to {args['--TARGET_PATH']}")

job.commit()
