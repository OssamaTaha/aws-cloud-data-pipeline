"""
Glue ETL Job: Clean Exchange Rates
Reads raw exchange rate JSON from S3, flattens, and writes to processed layer.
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
    'JOB_NAME', '--SOURCE_PATH', '--TARGET_PATH', '--CATALOG_DATABASE'
])
job.init(args['JOB_NAME'], args)

logger = glueContext.get_logger()

# Read raw JSON exchange rate data
logger.info(f"Reading raw exchange rates from {args['--SOURCE_PATH']}")
raw_df = spark.read.json(args['--SOURCE_PATH'])

logger.info(f"Raw records: {raw_df.count()}")

# Flatten the nested rates structure
from pyspark.sql.functions import explode, col, current_timestamp, lit, to_date

# Extract base currency and rates
flattened_df = (
    raw_df
    .select(
        col("base_code").alias("base_currency"),
        col("time_last_update_utc").alias("source_timestamp"),
        explode(col("rates")).alias("target_currency", "rate"),
    )
    .withColumn("rate", col("rate").cast("decimal(20,8)"))
    .withColumn("effective_date", to_date(col("source_timestamp")))
    .withColumn("processed_at", current_timestamp())
    .filter(col("rate").isNotNull())
    .dropDuplicates(["base_currency", "target_currency", "effective_date"])
)

logger.info(f"Flattened records: {flattened_df.count()}")

# Write partitioned by base currency and date
flattened_df.write \
    .mode("overwrite") \
    .partitionBy("base_currency", "effective_date") \
    .parquet(args['--TARGET_PATH'])

logger.info(f"Wrote exchange rates to {args['--TARGET_PATH']}")

job.commit()
