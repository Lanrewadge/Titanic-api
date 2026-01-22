#!/bin/bash
# Database Restore Script for Titanic API
# Usage: ./restore-db.sh [environment] [backup-timestamp|latest]

set -euo pipefail

# Configuration
ENVIRONMENT="${1:-production}"
BACKUP_ID="${2:-latest}"
S3_BUCKET="titanic-api-backups-${ENVIRONMENT}"
RESTORE_DIR="/tmp/restore"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

# Safety check
log_warn "⚠️  WARNING: This will restore the database from backup!"
log_warn "Environment: ${ENVIRONMENT}"
log_warn "Backup: ${BACKUP_ID}"
read -p "Are you sure you want to continue? (yes/no): " CONFIRM

if [[ "${CONFIRM}" != "yes" ]]; then
    log_info "Restore cancelled."
    exit 0
fi

# Create restore directory
mkdir -p "${RESTORE_DIR}"

# Get database credentials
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

# Download backup
if [[ "${BACKUP_ID}" == "latest" ]]; then
    BACKUP_S3_PATH="s3://${S3_BUCKET}/database/latest.sql.gz"
else
    BACKUP_S3_PATH="s3://${S3_BUCKET}/database/${BACKUP_ID}/"
    # Find the actual file
    BACKUP_FILE=$(aws s3 ls "${BACKUP_S3_PATH}" | head -1 | awk '{print $4}')
    BACKUP_S3_PATH="${BACKUP_S3_PATH}${BACKUP_FILE}"
fi

RESTORE_FILE="${RESTORE_DIR}/restore_${BACKUP_ID}.sql.gz"

log_info "Downloading backup from ${BACKUP_S3_PATH}..."
aws s3 cp "${BACKUP_S3_PATH}" "${RESTORE_FILE}"

# Restore database
log_info "Restoring database..."

# Drop existing connections
PGPASSWORD="${DB_PASS}" psql \
    -h "${DB_HOST}" \
    -p "${DB_PORT}" \
    -U "${DB_USER}" \
    -d postgres \
    -c "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname = '${DB_NAME}' AND pid <> pg_backend_pid();" || true

# Restore
gunzip -c "${RESTORE_FILE}" | PGPASSWORD="${DB_PASS}" psql \
    -h "${DB_HOST}" \
    -p "${DB_PORT}" \
    -U "${DB_USER}" \
    -d "${DB_NAME}"

log_info "Database restored successfully!"

# Cleanup
rm -f "${RESTORE_FILE}"

cat << EOF

=== Restore Summary ===
Environment: ${ENVIRONMENT}
Backup:      ${BACKUP_ID}
Database:    ${DB_NAME}
Status:      SUCCESS
=======================
EOF
