# ============================================
# AWS Glue — Database, Crawlers, Jobs
# ============================================

# Glue Data Catalog Database
resource "aws_glue_catalog_database" "data_catalog" {
  name        = "${var.project_name}_${var.environment}_catalog"
  description = "Central data catalog for the data pipeline"
}

# ============================================
# Glue Crawlers
# ============================================

resource "aws_glue_crawler" "raw_crawler" {
  name          = "${var.project_name}-${var.environment}-raw-crawler"
  role          = aws_iam_role.glue_role.arn
  database_name = aws_glue_catalog_database.data_catalog.name
  description   = "Crawl raw data in S3 and update catalog"

  s3_target {
    path = "s3://${aws_s3_bucket.raw.bucket}/"
  }

  schema_change_policy {
    delete_behavior = "LOG"
    update_behavior = "UPDATE_IN_DATABASE"
  }

  tags = {
    Environment = var.environment
    Layer       = "raw"
  }
}

resource "aws_glue_crawler" "processed_crawler" {
  name          = "${var.project_name}-${var.environment}-processed-crawler"
  role          = aws_iam_role.glue_role.arn
  database_name = aws_glue_catalog_database.data_catalog.name
  description   = "Crawl processed data in S3 and update catalog"

  s3_target {
    path = "s3://${aws_s3_bucket.processed.bucket}/"
  }

  schema_change_policy {
    delete_behavior = "LOG"
    update_behavior = "UPDATE_IN_DATABASE"
  }

  tags = {
    Environment = var.environment
    Layer       = "processed"
  }
}

# ============================================
# Glue Jobs (PySpark ETL)
# ============================================

resource "aws_glue_job" "clean_orders" {
  name     = "${var.project_name}-${var.environment}-clean-orders"
  role_arn = aws_iam_role.glue_role.arn

  command {
    name            = "glueetl"
    script_location = "s3://${aws_s3_bucket.scripts.bucket}/scripts/clean_orders.py"
    python_version  = "3"
    glue_version    = "4.0"
  }

  default_arguments = {
    "--job-language"               = "python"
    "--TempDir"                    = "s3://${aws_s3_bucket.scripts.bucket}/temp/"
    "--SOURCE_PATH"                = "s3://${aws_s3_bucket.raw.bucket}/orders/"
    "--TARGET_PATH"                = "s3://${aws_s3_bucket.processed.bucket}/orders/"
    "--CATALOG_DATABASE"           = aws_glue_catalog_database.data_catalog.name
    "--enable-continuous-cloudwatch-log" = "true"
    "--enable-metrics"             = "true"
  }

  timeout      = var.glue_job_timeout
  glue_version = "4.0"

  tags = {
    Environment = var.environment
    Job         = "clean-orders"
  }
}

resource "aws_glue_job" "clean_exchange_rates" {
  name     = "${var.project_name}-${var.environment}-clean-exchange-rates"
  role_arn = aws_iam_role.glue_role.arn

  command {
    name            = "glueetl"
    script_location = "s3://${aws_s3_bucket.scripts.bucket}/scripts/clean_exchange_rates.py"
    python_version  = "3"
    glue_version    = "4.0"
  }

  default_arguments = {
    "--job-language"               = "python"
    "--TempDir"                    = "s3://${aws_s3_bucket.scripts.bucket}/temp/"
    "--SOURCE_PATH"                = "s3://${aws_s3_bucket.raw.bucket}/exchange_rates/"
    "--TARGET_PATH"                = "s3://${aws_s3_bucket.processed.bucket}/exchange_rates/"
    "--CATALOG_DATABASE"           = aws_glue_catalog_database.data_catalog.name
    "--enable-continuous-cloudwatch-log" = "true"
    "--enable-metrics"             = "true"
  }

  timeout      = var.glue_job_timeout
  glue_version = "4.0"

  tags = {
    Environment = var.environment
    Job         = "clean-exchange-rates"
  }
}

resource "aws_glue_job" "join_analytics" {
  name     = "${var.project_name}-${var.environment}-join-analytics"
  role_arn = aws_iam_role.glue_role.arn

  command {
    name            = "glueetl"
    script_location = "s3://${aws_s3_bucket.scripts.bucket}/scripts/join_analytics.py"
    python_version  = "3"
    glue_version    = "4.0"
  }

  default_arguments = {
    "--job-language"               = "python"
    "--TempDir"                    = "s3://${aws_s3_bucket.scripts.bucket}/temp/"
    "--PROCESSED_PATH"             = "s3://${aws_s3_bucket.processed.bucket}/"
    "--TARGET_PATH"                = "s3://${aws_s3_bucket.curated.bucket}/analytics/"
    "--CATALOG_DATABASE"           = aws_glue_catalog_database.data_catalog.name
    "--enable-continuous-cloudwatch-log" = "true"
    "--enable-metrics"             = "true"
  }

  timeout      = var.glue_job_timeout
  glue_version = "4.0"

  tags = {
    Environment = var.environment
    Job         = "join-analytics"
  }
}

# ============================================
# Glue Triggers
# ============================================

resource "aws_glue_trigger" "on_raw_crawler_complete" {
  name = "${var.project_name}-${var.environment}-trigger-clean-orders"
  type = "CONDITIONAL"

  predicate {
    conditions {
      crawler_name = aws_glue_crawler.raw_crawler.name
      crawl_state  = "SUCCEEDED"
    }
    logical = "AND"
  }

  actions {
    job_name = aws_glue_job.clean_orders.name
  }

  tags = {
    Environment = var.environment
  }
}
