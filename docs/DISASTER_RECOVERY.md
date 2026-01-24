# Disaster Recovery Plan

## Overview

This document outlines the disaster recovery (DR) strategy for the Titanic API.

## Recovery Objectives

| Metric | Dev | Staging | Production |
|--------|-----|---------|------------|
| **RTO** (Recovery Time Objective) | 4 hours | 2 hours | 30 minutes |
| **RPO** (Recovery Point Objective) | 24 hours | 12 hours | 1 hour |

## Backup Strategy

### Database Backups

| Type | Frequency | Retention | Storage |
|------|-----------|-----------|---------|
| Automated RDS Snapshots | Daily | 7-30 days | AWS RDS |
| Manual Snapshots | Weekly | 90 days | AWS RDS |
| pg_dump to S3 | Daily (2 AM UTC) | 365 days | S3 + Glacier |
| Point-in-Time Recovery | Continuous | 7 days | AWS RDS |

### Application Backups

| Component | Backup Method | Frequency |
|-----------|---------------|-----------|
| Kubernetes Manifests | Git repository | Every commit |
| Terraform State | S3 with versioning | Every apply |
| ConfigMaps/Secrets | External Secrets Operator | Synced from AWS |
| Container Images | GHCR | Every build |

### Backup Locations

```
Primary Region: us-east-1
├── RDS Automated Backups
├── S3: titanic-api-backups
│   ├── database/
│   │   ├── YYYYMMDD_HHMMSS/
│   │   └── latest.sql.gz
│   └── config/
└── Secrets Manager

DR Region: us-west-2 (Production only)
├── S3 Cross-Region Replication
└── RDS Snapshot Copy
```

## Disaster Scenarios

### Scenario 1: Pod/Container Failure

**Impact**: Single pod unavailable
**RTO**: < 1 minute
**Recovery**: Automatic via Kubernetes

```bash
# Kubernetes automatically restarts failed pods
# HPA maintains minimum replicas
# No manual intervention required
```

### Scenario 2: Node Failure

**Impact**: Multiple pods unavailable
**RTO**: < 5 minutes
**Recovery**: Automatic via EKS

```bash
# EKS Auto Scaling Group replaces failed nodes
# Pods rescheduled to healthy nodes
# PDB ensures minimum availability
```

### Scenario 3: Database Corruption

**Impact**: Data integrity compromised
**RTO**: 30-60 minutes
**Recovery**: Restore from backup

```bash
# Option 1: Point-in-Time Recovery (preferred)
aws rds restore-db-instance-to-point-in-time \
    --source-db-instance-identifier titanic-api-production-db \
    --target-db-instance-identifier titanic-api-production-db-restored \
    --restore-time "2024-01-15T10:00:00Z"

# Option 2: Restore from snapshot
aws rds restore-db-instance-from-db-snapshot \
    --db-instance-identifier titanic-api-production-db-restored \
    --db-snapshot-identifier titanic-api-production-db-snapshot

# Option 3: Restore from S3 backup
./scripts/backup/restore-db.sh production latest
```

### Scenario 4: Region Failure

**Impact**: Complete service outage
**RTO**: 2-4 hours
**Recovery**: Failover to DR region

```bash
# 1. Deploy infrastructure to DR region
cd terraform
terraform init -backend-config=environments/backend-dr.hcl
terraform apply -var-file=environments/dr.tfvars

# 2. Restore database from cross-region replica
aws rds restore-db-instance-from-db-snapshot \
    --region us-west-2 \
    --db-instance-identifier titanic-api-dr-db \
    --db-snapshot-identifier <cross-region-snapshot>

# 3. Update DNS to point to DR region
aws route53 change-resource-record-sets ...

# 4. Deploy application
kubectl apply -k k8s/overlays/production
```

### Scenario 5: Accidental Deletion

**Impact**: Resources deleted
**RTO**: 30-60 minutes
**Recovery**: Restore from backups/IaC

```bash
# Kubernetes resources
kubectl apply -k k8s/overlays/production

# Terraform resources
terraform apply -var-file=environments/production.tfvars

# Database
./scripts/backup/restore-db.sh production <timestamp>
```

## Recovery Procedures

### Database Recovery Runbook

1. **Assess the situation**
   ```bash
   # Check RDS status
   aws rds describe-db-instances --db-instance-identifier titanic-api-production-db

   # Check recent backups
   aws s3 ls s3://titanic-api-backups/database/ --recursive | tail -10
   ```

2. **Notify stakeholders**
   - Post in #incidents Slack channel
   - Update status page

3. **Initiate recovery**
   ```bash
   # Scale down application to prevent writes
   kubectl scale deployment prod-titanic-api --replicas=0 -n titanic-production

   # Restore database (choose method based on scenario)
   ./scripts/backup/restore-db.sh production <backup-id>
   ```

4. **Verify recovery**
   ```bash
   # Test database connectivity
   PGPASSWORD=$DB_PASS psql -h $DB_HOST -U $DB_USER -d titanic -c "SELECT COUNT(*) FROM people;"

   # Scale application back up
   kubectl scale deployment prod-titanic-api --replicas=3 -n titanic-production
   ```

5. **Post-incident**
   - Verify all data integrity
   - Document incident timeline
   - Conduct post-mortem

### Application Recovery Runbook

1. **Identify the issue**
   ```bash
   kubectl get pods -n titanic-production
   kubectl describe deployment prod-titanic-api -n titanic-production
   kubectl logs -l app.kubernetes.io/name=titanic-api -n titanic-production --tail=100
   ```

2. **Rollback if needed**
   ```bash
   # Rollback to previous deployment
   kubectl rollout undo deployment/prod-titanic-api -n titanic-production

   # Or rollback to specific revision
   kubectl rollout undo deployment/prod-titanic-api --to-revision=2 -n titanic-production
   ```

3. **Redeploy from scratch**
   ```bash
   kubectl delete -k k8s/overlays/production
   kubectl apply -k k8s/overlays/production
   ```

## Testing Schedule

| Test Type | Frequency | Last Tested | Next Test |
|-----------|-----------|-------------|-----------|
| Backup Verification | Weekly | - | - |
| Restore Test (Dev) | Monthly | - | - |
| Restore Test (Prod) | Quarterly | - | - |
| Failover Test | Annually | - | - |

## Contacts

| Role | Contact | Escalation |
|------|---------|------------|
| On-Call DevOps | PagerDuty | - |
| DevOps Lead | devops-lead@example.com | 15 min |
| Engineering Manager | eng-manager@example.com | 30 min |
| CTO | cto@example.com | 1 hour |

## Monitoring & Alerts

| Alert | Condition | Action |
|-------|-----------|--------|
| Backup Failed | CronJob failure | Investigate, manual backup |
| RDS Storage Low | < 20% free | Increase storage |
| High Error Rate | > 5% for 5m | Investigate, potential rollback |
| API Down | 0 healthy pods | Auto-recovery, page on-call |

## Appendix

### Useful Commands

```bash
# List all RDS snapshots
aws rds describe-db-snapshots --db-instance-identifier titanic-api-production-db

# List S3 backups
aws s3 ls s3://titanic-api-backups/database/ --recursive

# Check backup CronJob status
kubectl get cronjob db-backup -n titanic
kubectl get jobs -n titanic -l app.kubernetes.io/name=db-backup

# Manual backup trigger
kubectl create job --from=cronjob/db-backup manual-backup-$(date +%s) -n titanic
```

### Recovery Time Estimates

| Action | Estimated Time |
|--------|----------------|
| Pod restart | 30 seconds |
| Node replacement | 5 minutes |
| RDS Point-in-Time Recovery | 15-30 minutes |
| RDS Snapshot Restore | 15-30 minutes |
| S3 Backup Restore | 10-20 minutes |
| Full Region Failover | 2-4 hours |
