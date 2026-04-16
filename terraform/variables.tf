variable "aws_region" {
  description = "AWS region for all resources"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
  default     = "data-pipeline"
}

variable "environment" {
  description = "Environment (dev/staging/prod)"
  type        = string
  default     = "dev"
}

variable "use_localstack" {
  description = "Use LocalStack instead of real AWS"
  type        = bool
  default     = true
}

variable "raw_retention_days" {
  description = "Days before transitioning raw data to IA"
  type        = number
  default     = 30
}

variable "processed_retention_days" {
  description = "Days before transitioning processed data to IA"
  type        = number
  default     = 90
}

variable "curated_retention_days" {
  description = "Days before transitioning curated data to Glacier"
  type        = number
  default     = 365
}

variable "glue_job_timeout" {
  description = "Glue job timeout in minutes"
  type        = number
  default     = 60
}
