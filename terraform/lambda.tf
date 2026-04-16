# ============================================
# Lambda Functions
# ============================================

# ============================================
# Lambda: API Ingestion (fetch exchange rates → S3)
# ============================================

data "archive_file" "ingestion_zip" {
  type        = "zip"
  source_dir  = "${path.module}/../lambda/ingestion"
  output_path = "${path.module}/.build/ingestion.zip"
}

resource "aws_lambda_function" "ingestion" {
  filename         = data.archive_file.ingestion_zip.output_path
  function_name    = "${var.project_name}-${var.environment}-ingestion"
  role             = aws_iam_role.lambda_role.arn
  handler          = "handler.lambda_handler"
  source_code_hash = data.archive_file.ingestion_zip.output_base64sha256
  runtime          = "python3.11"
  timeout          = 60
  memory_size      = 256

  environment {
    variables = {
      RAW_BUCKET   = aws_s3_bucket.raw.bucket
      ENVIRONMENT  = var.environment
    }
  }

  tags = {
    Environment = var.environment
    Purpose     = "api-ingestion"
  }
}

# CloudWatch scheduled trigger (daily at 06:00 UTC)
resource "aws_cloudwatch_event_rule" "ingestion_schedule" {
  name                = "${var.project_name}-${var.environment}-ingestion-schedule"
  description         = "Trigger API ingestion daily at 06:00 UTC"
  schedule_expression = "cron(0 6 * * ? *)"
}

resource "aws_cloudwatch_event_target" "ingestion_target" {
  rule      = aws_cloudwatch_event_rule.ingestion_schedule.name
  target_id = "IngestionLambda"
  arn       = aws_lambda_function.ingestion.arn
}

resource "aws_lambda_permission" "allow_cloudwatch_ingestion" {
  statement_id  = "AllowExecutionFromCloudWatch"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.ingestion.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.ingestion_schedule.arn
}

# ============================================
# Lambda: Validation (data quality checks)
# ============================================

data "archive_file" "validation_zip" {
  type        = "zip"
  source_dir  = "${path.module}/../lambda/validation"
  output_path = "${path.module}/.build/validation.zip"
}

resource "aws_lambda_function" "validation" {
  filename         = data.archive_file.validation_zip.output_path
  function_name    = "${var.project_name}-${var.environment}-validation"
  role             = aws_iam_role.lambda_role.arn
  handler          = "handler.lambda_handler"
  source_code_hash = data.archive_file.validation_zip.output_base64sha256
  runtime          = "python3.11"
  timeout          = 120
  memory_size      = 256

  environment {
    variables = {
      RAW_BUCKET       = aws_s3_bucket.raw.bucket
      PROCESSED_BUCKET = aws_s3_bucket.processed.bucket
      ENVIRONMENT      = var.environment
    }
  }

  tags = {
    Environment = var.environment
    Purpose     = "data-validation"
  }
}

# ============================================
# Lambda: Trigger Glue Crawler
# ============================================

data "archive_file" "trigger_crawler_zip" {
  type        = "zip"
  source_dir  = "${path.module}/../lambda/trigger_crawler"
  output_path = "${path.module}/.build/trigger_crawler.zip"
}

resource "aws_lambda_function" "trigger_crawler" {
  filename         = data.archive_file.trigger_crawler_zip.output_path
  function_name    = "${var.project_name}-${var.environment}-trigger-crawler"
  role             = aws_iam_role.lambda_role.arn
  handler          = "handler.lambda_handler"
  source_code_hash = data.archive_file.trigger_crawler_zip.output_base64sha256
  runtime          = "python3.11"
  timeout          = 30
  memory_size      = 128

  environment {
    variables = {
      CRAWLER_NAME = aws_glue_crawler.raw_crawler.name
      ENVIRONMENT  = var.environment
    }
  }

  tags = {
    Environment = var.environment
    Purpose     = "crawler-trigger"
  }
}

# S3 event notification → trigger_crawler Lambda
resource "aws_s3_bucket_notification" "raw_notification" {
  bucket = aws_s3_bucket.raw.id

  lambda_function {
    lambda_function_arn = aws_lambda_function.trigger_crawler.arn
    events              = ["s3:ObjectCreated:*"]
    prefix              = "orders/"
  }

  depends_on = [aws_lambda_permission.allow_s3_trigger]
}

resource "aws_lambda_permission" "allow_s3_trigger" {
  statement_id  = "AllowExecutionFromS3"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.trigger_crawler.function_name
  principal     = "s3.amazonaws.com"
  source_arn    = aws_s3_bucket.raw.arn
}
