# ============================================
# S3 Buckets — Data Lake (raw/processed/curated)
# ============================================

resource "aws_s3_bucket" "raw" {
  bucket = "${var.project_name}-${var.environment}-raw"
  tags = {
    Environment = var.environment
    Layer       = "raw"
    ManagedBy   = "terraform"
  }
}

resource "aws_s3_bucket" "processed" {
  bucket = "${var.project_name}-${var.environment}-processed"
  tags = {
    Environment = var.environment
    Layer       = "processed"
    ManagedBy   = "terraform"
  }
}

resource "aws_s3_bucket" "curated" {
  bucket = "${var.project_name}-${var.environment}-curated"
  tags = {
    Environment = var.environment
    Layer       = "curated"
    ManagedBy   = "terraform"
  }
}

# Scripts bucket for Glue jobs
resource "aws_s3_bucket" "scripts" {
  bucket = "${var.project_name}-${var.environment}-scripts"
  tags = {
    Environment = var.environment
    Purpose     = "glue-scripts"
    ManagedBy   = "terraform"
  }
}

# ============================================
# Lifecycle Policies — Cost optimization
# ============================================

resource "aws_s3_bucket_lifecycle_configuration" "raw_lifecycle" {
  bucket = aws_s3_bucket.raw.id

  rule {
    id     = "raw-to-ia"
    status = "Enabled"

    transition {
      days          = var.raw_retention_days
      storage_class = "STANDARD_IA"
    }

    transition {
      days          = var.raw_retention_days * 3
      storage_class = "GLACIER"
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "processed_lifecycle" {
  bucket = aws_s3_bucket.processed.id

  rule {
    id     = "processed-to-ia"
    status = "Enabled"

    transition {
      days          = var.processed_retention_days
      storage_class = "STANDARD_IA"
    }

    transition {
      days          = var.processed_retention_days * 2
      storage_class = "GLACIER"
    }
  }
}

# ============================================
# Encryption — Server-side encryption (SSE-S3)
# ============================================

resource "aws_s3_bucket_server_side_encryption_configuration" "raw_encryption" {
  bucket = aws_s3_bucket.raw.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "processed_encryption" {
  bucket = aws_s3_bucket.processed.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "curated_encryption" {
  bucket = aws_s3_bucket.curated.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# ============================================
# Block public access
# ============================================

resource "aws_s3_bucket_public_access_block" "raw_public" {
  bucket                  = aws_s3_bucket.raw.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_public_access_block" "processed_public" {
  bucket                  = aws_s3_bucket.processed.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_public_access_block" "curated_public" {
  bucket                  = aws_s3_bucket.curated.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
