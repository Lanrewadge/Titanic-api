# Disaster Recovery

## Objectives
| Metric | Target |
|--------|--------|
| RTO | 30 minutes |
| RPO | 1 hour |

## Backup Strategy
- **Database**: Daily CronJob → S3 (30-day retention)
- **RDS**: Automated snapshots (7-day retention)
- **Config**: Git + Terraform state in S3

## Recovery Procedures

### Pod Failure
- Automatic (Kubernetes), <1 min

### Node Failure
- Automatic (ASG), <5 min

### Database Restore
```bash
aws s3 cp s3://bucket/backup.sql .
psql -h $DB_HOST -U titanic < backup.sql
```

### Full Recovery
```bash
cd terraform && terraform apply
kubectl apply -k k8s/overlays/production
```
