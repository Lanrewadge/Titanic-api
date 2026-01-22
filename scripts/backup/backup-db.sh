#!/bin/bash
# Database Backup Script for Titanic API
# Usage: ./backup-db.sh [environment]

set -euo pipefail

# Configuration
ENVIRONMENT="${1:-production}"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_DIR="/tmp/backups"
S3_BUCKET="titanic-api-backups-${ENVIRONMENT}"
RETENTION_DAYS=30

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

# Create backup directory
mkdir -p "${BACKUP_DIR}"

# Get database credentials from AWS Secrets Manager
log_info "Fetching database credentials..."
DB_SECRET=$(aws secretsmanager get-secret-value \
    --secret-id "titanic-api-${ENVIRONMENT}/db-credentials" \
    --query 'SecretString' \
    --output text)

DB_HOST=$(echo "$DB_SECRET" | jq -r '.host')
DB_PORT=$(echo "$DB_SECRET" | jq -r '.port')
DB_NAME=$(echo "$DB_SECRET" | jq -r '.database')
DB_USER=$(echo "$DB_SECRET" | jq -r '.username')
DB_PASS=$(echo "$DB_SECRET" | jq -r '.password')

BACKUP_FILE="${BACKUP_DIR}/${DB_NAME}_${ENVIRONMENT}_${TIMESTAMP}.sql.gz"

# Create backup
log_info "Creating database backup..."
PGPASSWORD="${DB_PASS}" pg_dump \
    -h "${DB_HOST}" \
    -p "${DB_PORT}" \
    -U "${DB_USER}" \
    -d "${DB_NAME}" \
    --format=plain \
    --no-owner \
    --no-acl \
    | gzip > "${BACKUP_FILE}"

BACKUP_SIZE=$(du -h "${BACKUP_FILE}" | cut -f1)
log_info "Backup created: ${BACKUP_FILE} (${BACKUP_SIZE})"

# Upload to S3
log_info "Uploading backup to S3..."
aws s3 cp "${BACKUP_FILE}" "s3://${S3_BUCKET}/database/${TIMESTAMP}/" \
    --storage-class STANDARD_IA

# Create latest symlink
aws s3 cp "${BACKUP_FILE}" "s3://${S3_BUCKET}/database/latest.sql.gz"

log_info "Backup uploaded to s3://${S3_BUCKET}/database/${TIMESTAMP}/"

# Cleanup old local backups
log_info "Cleaning up local backups older than ${RETENTION_DAYS} days..."
find "${BACKUP_DIR}" -name "*.sql.gz" -mtime +${RETENTION_DAYS} -delete

# Cleanup old S3 backups (handled by S3 Lifecycle policy, but verify)
log_info "Backup completed successfully!"

# Output backup metadata
cat << EOF

=== Backup Summary ===
Environment: ${ENVIRONMENT}
Timestamp:   ${TIMESTAMP}
Database:    ${DB_NAME}
Size:        ${BACKUP_SIZE}
S3 Location: s3://${S3_BUCKET}/database/${TIMESTAMP}/
=======================
EOF
