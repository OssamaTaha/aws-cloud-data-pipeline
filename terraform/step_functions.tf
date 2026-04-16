# ============================================
# Step Functions — Pipeline Orchestration
# ============================================

resource "aws_sfn_state_machine" "pipeline" {
  name     = "${var.project_name}-${var.environment}-pipeline"
  role_arn = aws_iam_role.sfn_role.arn

  definition = jsonencode({
    Comment = "Data pipeline orchestration — Crawl → ETL → Validate → Curate"
    StartAt = "StartRawCrawler"
    States = {
      StartRawCrawler = {
        Type     = "Task"
        Resource = "arn:aws:states:::glue:startCrawler.sync"
        Parameters = {
          Name = aws_glue_crawler.raw_crawler.name
        }
        Next = "RunCleanOrders"
        Catch = [
          {
            ErrorEquals = ["States.ALL"]
            Next        = "NotifyFailure"
          }
        ]
      }

      RunCleanOrders = {
        Type     = "Task"
        Resource = "arn:aws:states:::glue:startJobRun.sync"
        Parameters = {
          JobName = aws_glue_job.clean_orders.name
        }
        Next = "RunCleanExchangeRates"
        Catch = [
          {
            ErrorEquals = ["States.ALL"]
            Next        = "NotifyFailure"
          }
        ]
      }

      RunCleanExchangeRates = {
        Type     = "Task"
        Resource = "arn:aws:states:::glue:startJobRun.sync"
        Parameters = {
          JobName = aws_glue_job.clean_exchange_rates.name
        }
        Next = "ValidateData"
        Catch = [
          {
            ErrorEquals = ["States.ALL"]
            Next        = "NotifyFailure"
          }
        ]
      }

      ValidateData = {
        Type     = "Task"
        Resource = aws_lambda_function.validation.arn
        Next     = "StartProcessedCrawler"
        Catch = [
          {
            ErrorEquals = ["States.ALL"]
            Next        = "NotifyFailure"
          }
        ]
      }

      StartProcessedCrawler = {
        Type     = "Task"
        Resource = "arn:aws:states:::glue:startCrawler.sync"
        Parameters = {
          Name = aws_glue_crawler.processed_crawler.name
        }
        Next = "RunJoinAnalytics"
        Catch = [
          {
            ErrorEquals = ["States.ALL"]
            Next        = "NotifyFailure"
          }
        ]
      }

      RunJoinAnalytics = {
        Type     = "Task"
        Resource = "arn:aws:states:::glue:startJobRun.sync"
        Parameters = {
          JobName = aws_glue_job.join_analytics.name
        }
        Next = "NotifySuccess"
        Catch = [
          {
            ErrorEquals = ["States.ALL"]
            Next        = "NotifyFailure"
          }
        ]
      }

      NotifySuccess = {
        Type     = "Task"
        Resource = "arn:aws:states:::sns:publish"
        Parameters = {
          TopicArn = aws_sns_topic.alerts.arn
          Subject  = "[SUCCESS] Data Pipeline Completed"
          Message  = "All pipeline stages completed successfully."
        }
        End = true
      }

      NotifyFailure = {
        Type     = "Task"
        Resource = "arn:aws:states:::sns:publish"
        Parameters = {
          TopicArn = aws_sns_topic.alerts.arn
          Subject  = "[FAILURE] Data Pipeline Failed"
          Message  = "Pipeline failed. Check CloudWatch logs for details."
        }
        End = true
      }
    }
  })

  tags = {
    Environment = var.environment
  }
}
