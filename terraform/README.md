# Terraform Infrastructure

AWS infrastructure for Titanic API using Terraform.

## Architecture

- **VPC**: Multi-AZ with public, private, and database subnets
- **EKS**: Managed Kubernetes cluster with managed node groups
- **RDS**: PostgreSQL with Multi-AZ (production only)
- **Secrets Manager**: Database credentials storage
- **IAM**: IRSA for secure pod-level AWS access

## Prerequisites

- AWS CLI configured with appropriate credentials
- Terraform >= 1.5.0
- kubectl

## Bootstrap (First Time Only)

```bash
cd bootstrap
terraform init
terraform apply
```

This creates the S3 bucket and DynamoDB table for state management.

## Usage

### Initialize

```bash
# Development
terraform init -backend-config=environments/backend-dev.hcl

# Production
terraform init -backend-config=environments/backend-production.hcl
```

### Plan

```bash
# Development
terraform plan -var-file=environments/dev.tfvars

# Production
terraform plan -var-file=environments/production.tfvars
```

### Apply

```bash
# Development
terraform apply -var-file=environments/dev.tfvars

# Production
terraform apply -var-file=environments/production.tfvars
```

### Configure kubectl

```bash
aws eks update-kubeconfig --region us-east-1 --name titanic-api-dev
```

## Cost Estimation (Monthly)

| Resource | Dev | Staging | Production |
|----------|-----|---------|------------|
| EKS Cluster | $73 | $73 | $73 |
| EC2 Nodes (2-3x t3.medium/large) | ~$60-90 | ~$60-90 | ~$180-300 |
| RDS (t3.micro/small/medium) | ~$15 | ~$30 | ~$65 |
| NAT Gateway | ~$32 | ~$32 | ~$96 (3x) |
| Data Transfer | ~$10 | ~$20 | ~$50 |
| **Total** | **~$190** | **~$215** | **~$465+** |

*Estimates vary based on usage. Use AWS Cost Calculator for accurate estimates.*

## Outputs

After apply, use these outputs:
- `eks_cluster_endpoint`: Kubernetes API endpoint
- `rds_endpoint`: Database connection endpoint
- `db_secret_arn`: ARN for database credentials in Secrets Manager
