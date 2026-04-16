# ============================================
# SNS + CloudWatch — Monitoring & Alerts
# ============================================

# SNS Topic for alerts
resource "aws_sns_topic" "alerts" {
  name = "${var.project_name}-${var.environment}-alerts"
  tags = {
    Environment = var.environment
  }
}

# CloudWatch Dashboard
resource "aws_cloudwatch_dashboard" "pipeline" {
  dashboard_name = "${var.project_name}-${var.environment}-dashboard"
  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6
        properties = {
          title  = "Glue Job Runs"
          region = var.aws_region
          metrics = [
            ["AWS/Glue", "glue.driver.aggregate.numCompletedStages", "JobName", aws_glue_job.clean_orders.name],
            [".", ".", ".", aws_glue_job.clean_exchange_rates.name],
            [".", ".", ".", aws_glue_job.join_analytics.name],
          ]
          period = 300
          stat   = "Sum"
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 0
        width  = 12
        height = 6
        properties = {
          title  = "Lambda Invocations"
          region = var.aws_region
          metrics = [
            ["AWS/Lambda", "Invocations", "FunctionName", aws_lambda_function.ingestion.function_name],
            [".", ".", ".", aws_lambda_function.validation.function_name],
            [".", ".", ".", aws_lambda_function.trigger_crawler.function_name],
          ]
          period = 300
          stat   = "Sum"
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 6
        width  = 12
        height = 6
        properties = {
          title  = "S3 Bucket Sizes"
          region = var.aws_region
          metrics = [
            ["AWS/S3", "BucketSizeBytes", "BucketName", aws_s3_bucket.raw.bucket, "StorageType", "StandardStorage"],
            [".", ".", ".", aws_s3_bucket.processed.bucket, ".", "."],
            [".", ".", ".", aws_s3_bucket.curated.bucket, ".", "."],
          ]
          period = 86400
          stat   = "Average"
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 6
        width  = 12
        height = 6
        properties = {
          title  = "Lambda Errors"
          region = var.aws_region
          metrics = [
            ["AWS/Lambda", "Errors", "FunctionName", aws_lambda_function.ingestion.function_name],
            [".", ".", ".", aws_lambda_function.validation.function_name],
          ]
          period = 300
          stat   = "Sum"
        }
      }
    ]
  })
}

# CloudWatch Alarm — Glue job failures
resource "aws_cloudwatch_metric_alarm" "glue_job_failures" {
  alarm_name          = "${var.project_name}-${var.environment}-glue-failures"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "glue.driver.aggregate.numFailedTasks"
  namespace           = "AWS/Glue"
  period              = 300
  statistic           = "Sum"
  threshold           = 0
  alarm_description   = "Alert when any Glue job fails"
  alarm_actions       = [aws_sns_topic.alerts.arn]
}

# CloudWatch Alarm — Lambda errors
resource "aws_cloudwatch_metric_alarm" "lambda_errors" {
  alarm_name          = "${var.project_name}-${var.environment}-lambda-errors"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "Errors"
  namespace           = "AWS/Lambda"
  period              = 300
  statistic           = "Sum"
  threshold           = 0
  alarm_description   = "Alert when any Lambda function has errors"
  alarm_actions       = [aws_sns_topic.alerts.arn]

  dimensions = {
    FunctionName = aws_lambda_function.ingestion.function_name
  }
}
