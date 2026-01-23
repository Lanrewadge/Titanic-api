# Backup Infrastructure Module

variable "environment" {
  type = string
}

variable "project_name" {
  type = string
}

variable "eks_oidc_provider_arn" {
  type = string
}

variable "rds_instance_arn" {
  type = string
}

locals {
  name_prefix = "${var.project_name}-${var.environment}"
}

# Get current AWS account ID
data "aws_caller_identity" "current" {}

# KMS key for backup encryption
resource "aws_kms_key" "backups" {
  description             = "KMS key for backup encryption"
  deletion_window_in_days = 30
  enable_key_rotation     = true

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "Enable IAM User Permissions"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      }
    ]
  })

  tags = {
    Name        = "${local.name_prefix}-backups-key"
    Environment = var.environment
  }
}

resource "aws_kms_alias" "backups" {
  name          = "alias/${local.name_prefix}-backups"
  target_key_id = aws_kms_key.backups.key_id
}

# S3 Bucket for backups
resource "aws_s3_bucket" "backups" {
  bucket = "${local.name_prefix}-backups"

  tags = {
    Name        = "${local.name_prefix}-backups"
    Environment = var.environment
  }
}

resource "aws_s3_bucket_versioning" "backups" {
  bucket = aws_s3_bucket.backups.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "backups" {
  bucket = aws_s3_bucket.backups.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.backups.arn
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "backups" {
  bucket = aws_s3_bucket.backups.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# KMS key for backup logs encryption
resource "aws_kms_key" "backups_logs" {
  description             = "KMS key for backup logs encryption"
  deletion_window_in_days = 30
  enable_key_rotation     = true

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "Enable IAM User Permissions"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "Allow S3 Service"
        Effect = "Allow"
        Principal = {
          Service = "s3.amazonaws.com"
        }
        Action = [
          "kms:GenerateDataKey*",
          "kms:Decrypt"
        ]
        Resource = "*"
      }
    ]
  })

  tags = {
    Name        = "${local.name_prefix}-backups-logs-key"
    Environment = var.environment
  }
}

# S3 Bucket for backup access logs
resource "aws_s3_bucket" "backups_logs" {
  bucket = "${local.name_prefix}-backups-logs"

  tags = {
    Name        = "${local.name_prefix}-backups-logs"
    Environment = var.environment
  }
}

resource "aws_s3_bucket_versioning" "backups_logs" {
  bucket = aws_s3_bucket.backups_logs.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "backups_logs" {
  bucket = aws_s3_bucket.backups_logs.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.backups_logs.arn
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "backups_logs" {
  bucket = aws_s3_bucket.backups_logs.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "backups_logs" {
  bucket = aws_s3_bucket.backups_logs.id

  rule {
    id     = "expire-logs"
    status = "Enabled"

    expiration {
      days = 90
    }
  }
}

# Enable access logging on the backups bucket
resource "aws_s3_bucket_logging" "backups" {
  bucket = aws_s3_bucket.backups.id

  target_bucket = aws_s3_bucket.backups_logs.id
  target_prefix = "backup-access-logs/"
}

# Lifecycle policy for backup retention
resource "aws_s3_bucket_lifecycle_configuration" "backups" {
  bucket = aws_s3_bucket.backups.id

  rule {
    id     = "backup-retention"
    status = "Enabled"

    filter {
      prefix = "database/"
    }

    # Move to IA after 30 days
    transition {
      days          = 30
      storage_class = "STANDARD_IA"
    }

    # Move to Glacier after 90 days
    transition {
      days          = 90
      storage_class = "GLACIER"
    }

    # Delete after 365 days (production) or 90 days (non-prod)
    expiration {
      days = var.environment == "production" ? 365 : 90
    }

    # Delete old versions after 30 days
    noncurrent_version_expiration {
      noncurrent_days = 30
    }
  }
}

# Cross-region replication for production
resource "aws_s3_bucket" "backups_replica" {
  count    = var.environment == "production" ? 1 : 0
  provider = aws.replica
  bucket   = "${local.name_prefix}-backups-replica"

  tags = {
    Name        = "${local.name_prefix}-backups-replica"
    Environment = var.environment
  }
}

resource "aws_s3_bucket_versioning" "backups_replica" {
  count    = var.environment == "production" ? 1 : 0
  provider = aws.replica
  bucket   = aws_s3_bucket.backups_replica[0].id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "backups_replica" {
  count    = var.environment == "production" ? 1 : 0
  provider = aws.replica
  bucket   = aws_s3_bucket.backups_replica[0].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "aws:kms"
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "backups_replica" {
  count    = var.environment == "production" ? 1 : 0
  provider = aws.replica
  bucket   = aws_s3_bucket.backups_replica[0].id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "backups_replica" {
  count    = var.environment == "production" ? 1 : 0
  provider = aws.replica
  bucket   = aws_s3_bucket.backups_replica[0].id

  rule {
    id     = "replica-retention"
    status = "Enabled"

    expiration {
      days = 365
    }

    noncurrent_version_expiration {
      noncurrent_days = 30
    }
  }
}

# IAM Role for backup jobs (IRSA)
resource "aws_iam_role" "backup" {
  name = "${local.name_prefix}-backup"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = var.eks_oidc_provider_arn
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = {
            "${replace(var.eks_oidc_provider_arn, "/^arn:aws:iam::[0-9]+:oidc-provider\\//", "")}:sub" = "system:serviceaccount:titanic:db-backup"
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy" "backup" {
  name = "${local.name_prefix}-backup"
  role = aws_iam_role.backup.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:GetObject",
          "s3:ListBucket"
        ]
        Resource = [
          aws_s3_bucket.backups.arn,
          "${aws_s3_bucket.backups.arn}/*"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "kms:Decrypt",
          "kms:GenerateDataKey"
        ]
        Resource = [
          aws_kms_key.backups.arn
        ]
      }
    ]
  })
}

# RDS Automated Backups (already configured in main.tf, this adds snapshot copy)
resource "aws_db_instance_automated_backups_replication" "backup" {
  count                  = var.environment == "production" ? 1 : 0
  source_db_instance_arn = var.rds_instance_arn
  retention_period       = 14
}

output "backup_bucket_name" {
  value = aws_s3_bucket.backups.id
}

output "backup_role_arn" {
  value = aws_iam_role.backup.arn
}
