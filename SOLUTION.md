# Titanic API - DevOps Solution

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              AWS Cloud (us-east-1)                          │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│  ┌─────────────┐     ┌──────────────────────────────────────────────────┐  │
│  │   Route 53  │────▶│              Application Load Balancer           │  │
│  │    (DNS)    │     │                  (HTTPS/TLS)                     │  │
│  └─────────────┘     └──────────────────────────────────────────────────┘  │
│                                        │                                    │
│                                        ▼                                    │
│  ┌──────────────────────────────────────────────────────────────────────┐  │
│  │                         VPC (10.0.0.0/16)                            │  │
│  │  ┌────────────────────────────────────────────────────────────────┐  │  │
│  │  │                    Public Subnets (3 AZs)                      │  │  │
│  │  │                      NAT Gateway(s)                            │  │  │
│  │  └────────────────────────────────────────────────────────────────┘  │  │
│  │                                │                                     │  │
│  │  ┌────────────────────────────────────────────────────────────────┐  │  │
│  │  │                   Private Subnets (3 AZs)                      │  │  │
│  │  │  ┌──────────────────────────────────────────────────────────┐  │  │  │
│  │  │  │                    EKS Cluster                           │  │  │  │
│  │  │  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐      │  │  │  │
│  │  │  │  │  API Pod    │  │  API Pod    │  │  API Pod    │      │  │  │  │
│  │  │  │  │  (Flask)    │  │  (Flask)    │  │  (Flask)    │      │  │  │  │
│  │  │  │  └─────────────┘  └─────────────┘  └─────────────┘      │  │  │  │
│  │  │  │         │                │                │              │  │  │  │
│  │  │  │         └────────────────┼────────────────┘              │  │  │  │
│  │  │  │                          ▼                               │  │  │  │
│  │  │  │  ┌──────────────────────────────────────────────────┐   │  │  │  │
│  │  │  │  │              Monitoring Stack                     │   │  │  │  │
│  │  │  │  │    Prometheus  │  Grafana  │  Loki  │  Promtail  │   │  │  │  │
│  │  │  │  └──────────────────────────────────────────────────┘   │  │  │  │
│  │  │  └──────────────────────────────────────────────────────────┘  │  │  │
│  │  └────────────────────────────────────────────────────────────────┘  │  │
│  │                                │                                     │  │
│  │  ┌────────────────────────────────────────────────────────────────┐  │  │
│  │  │                   Database Subnets (3 AZs)                     │  │  │
│  │  │  ┌──────────────────────────────────────────────────────────┐  │  │  │
│  │  │  │              RDS PostgreSQL (Multi-AZ)                   │  │  │  │
│  │  │  │                 Primary + Standby                        │  │  │  │
│  │  │  └──────────────────────────────────────────────────────────┘  │  │  │
│  │  └────────────────────────────────────────────────────────────────┘  │  │
│  └──────────────────────────────────────────────────────────────────────┘  │
│                                                                             │
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐            │
│  │ Secrets Manager │  │   S3 (Backups)  │  │   CloudWatch    │            │
│  └─────────────────┘  └─────────────────┘  └─────────────────┘            │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘

                              CI/CD Pipeline
┌─────────────────────────────────────────────────────────────────────────────┐
│  GitHub Actions                                                             │
│  ┌─────────┐    ┌─────────┐    ┌─────────┐    ┌─────────┐    ┌─────────┐  │
│  │  Lint   │───▶│  Test   │───▶│  Scan   │───▶│  Build  │───▶│ Deploy  │  │
│  │         │    │         │    │ (Trivy) │    │ (GHCR)  │    │  (K8s)  │  │
│  └─────────┘    └─────────┘    └─────────┘    └─────────┘    └─────────┘  │
└─────────────────────────────────────────────────────────────────────────────┘
```

## Project Structure

```
titanic-api/
├── src/                          # Application source code
│   ├── app.py                    # Flask app factory with observability
│   ├── config.py                 # Environment configurations
│   ├── models/                   # SQLAlchemy models
│   └── views/                    # API endpoints
├── tests/                        # Test suite
│
├── Dockerfile                    # Multi-stage build
├── docker-compose.yml            # Production compose
├── docker-compose.dev.yml        # Development override
├── Makefile                      # Developer commands
│
├── k8s/                          # Kubernetes manifests
│   ├── base/                     # Base Kustomize resources
│   │   ├── deployment.yaml
│   │   ├── service.yaml
│   │   ├── hpa.yaml
│   │   ├── networkpolicy.yaml
│   │   ├── database/
│   │   ├── monitoring/
│   │   ├── security/
│   │   └── backup/
│   └── overlays/                 # Environment overrides
│       ├── dev/
│       ├── staging/
│       └── production/
│
├── terraform/                    # Infrastructure as Code
│   ├── main.tf                   # VPC, EKS, RDS
│   ├── variables.tf
│   ├── outputs.tf
│   ├── bootstrap/                # State backend setup
│   ├── modules/backup/           # Backup infrastructure
│   └── environments/             # Per-env tfvars
│
├── .github/workflows/            # CI/CD pipelines
│   ├── ci.yml                    # Build, test, scan
│   ├── cd.yml                    # Deploy to environments
│   ├── pr-check.yml              # PR validation
│   └── security-scan.yml         # Security scanning
│
├── monitoring/                   # Observability stack
│   ├── prometheus/
│   ├── grafana/
│   ├── loki/
│   └── promtail/
│
├── scripts/backup/               # Backup scripts
│
├── docs/                         # Documentation
│   ├── SECURITY.md
│   └── DISASTER_RECOVERY.md
│
└── SOLUTION.md                   # This file
```

## Quick Start

### Local Development

```bash
# Clone repository
git clone https://github.com/your-org/titanic-api.git
cd titanic-api

# Start development environment (with hot-reload)
make dev

# Or production mode
make run

# Access
curl http://localhost:5000/
curl http://localhost:5000/people
```

### Deploy to Kubernetes

```bash
# Prerequisites: kubectl configured, kustomize installed

# Deploy to dev
kubectl apply -k k8s/overlays/dev

# Deploy to production
kubectl apply -k k8s/overlays/production

# Verify
kubectl get pods -n titanic-production
```

### Deploy Infrastructure (Terraform)

```bash
cd terraform

# First time: bootstrap state backend
cd bootstrap && terraform init && terraform apply && cd ..

# Initialize with backend
terraform init -backend-config=environments/backend-production.hcl

# Plan and apply
terraform plan -var-file=environments/production.tfvars
terraform apply -var-file=environments/production.tfvars

# Configure kubectl
aws eks update-kubeconfig --region us-east-1 --name titanic-api-production
```

## Design Decisions & Trade-offs

### 1. Containerization

| Decision | Rationale |
|----------|-----------|
| Multi-stage Dockerfile | Reduces image size (~150MB), separates build from runtime |
| Python 3.11-slim base | Balance between size and compatibility |
| Non-root user | Security best practice, required for PSS restricted |

**Trade-off**: Slightly more complex Dockerfile, but significantly better security and smaller images.

### 2. Kubernetes

| Decision | Rationale |
|----------|-----------|
| Kustomize over Helm | Simpler for this use case, native kubectl support |
| StatefulSet for DB | Data persistence, stable network identity |
| HPA on CPU/Memory | Auto-scaling based on actual resource usage |
| PDB with minAvailable | Ensures availability during updates |

**Trade-off**: Using in-cluster PostgreSQL for simplicity. Production should use RDS (implemented in Terraform).

### 3. CI/CD

| Decision | Rationale |
|----------|-----------|
| GitHub Actions | Native integration, free for public repos |
| Separate CI/CD workflows | Clear separation of concerns |
| GHCR for images | Integrated with GitHub, no additional registry needed |
| Environment protection | Manual approval for production |

**Trade-off**: Workflow complexity vs deployment safety.

### 4. Observability

| Decision | Rationale |
|----------|-----------|
| Prometheus + Grafana | Industry standard, extensive ecosystem |
| Loki for logs | Integrates with Grafana, cost-effective |
| JSON structured logging | Machine-parseable, better for aggregation |
| OpenTelemetry | Vendor-neutral, future-proof |

**Trade-off**: Self-managed stack requires maintenance. Consider managed services (Datadog, New Relic) for reduced operational burden.

### 5. Infrastructure

| Decision | Rationale |
|----------|-----------|
| AWS (EKS + RDS) | Mature managed services, wide adoption |
| Multi-AZ deployment | High availability |
| Private subnets | Security, no direct internet access |
| IRSA for IAM | Pod-level AWS permissions, no static credentials |

**Trade-off**: Higher cost for Multi-AZ, but necessary for production reliability.

### 6. Security

| Decision | Rationale |
|----------|-----------|
| External Secrets Operator | No secrets in Git, centralized management |
| Network Policies | Zero-trust, explicit allow rules |
| Pod Security Standards | Enforced at namespace level |
| Trivy + Checkov | Comprehensive scanning (containers, IaC, deps) |

**Trade-off**: More complex setup, but significantly improved security posture.

## Cost Estimation (Monthly)

| Resource | Dev | Staging | Production |
|----------|-----|---------|------------|
| EKS Control Plane | $73 | $73 | $73 |
| EC2 Nodes (t3.medium/large) | $60 | $90 | $270 |
| RDS PostgreSQL | $15 | $30 | $130 (Multi-AZ) |
| NAT Gateway | $32 | $32 | $96 |
| ALB | $16 | $16 | $16 |
| S3 + Data Transfer | $10 | $15 | $30 |
| Secrets Manager | $1 | $1 | $2 |
| **Total** | **~$207** | **~$257** | **~$617** |

*Estimates based on us-east-1 pricing. Actual costs vary with usage.*

### Cost Optimization Recommendations

1. **Dev/Staging**: Use Spot instances (50-70% savings)
2. **Production**: Reserved Instances for predictable workloads (30-40% savings)
3. **All**: Right-size based on actual metrics after 2-4 weeks of operation
4. **Storage**: S3 lifecycle policies move old backups to Glacier

## Known Limitations

1. **Single Region**: DR requires manual failover to us-west-2
2. **No Service Mesh**: mTLS between services not implemented (add Istio/Linkerd for zero-trust)
3. **Basic Auth**: JWT setup mentioned but not fully implemented
4. **No APM**: Consider adding Datadog/New Relic for deeper insights
5. **Manual DNS**: Route 53 not automated in Terraform

## Future Improvements

1. **GitOps**: Implement ArgoCD or Flux for declarative deployments
2. **Service Mesh**: Add Istio for mTLS, traffic management
3. **Multi-Region**: Active-active deployment with Global Accelerator
4. **Chaos Engineering**: Add Chaos Monkey/Litmus for resilience testing
5. **Cost Monitoring**: Implement Kubecost for K8s cost visibility
6. **Policy as Code**: Add OPA/Gatekeeper for admission control

## Monitoring Dashboards

Access Grafana at `https://grafana.titanic-api.example.com` (admin/admin for dev).

### Available Dashboards

1. **Titanic API Overview**: Request rate, error rate, latency percentiles
2. **Resource Usage**: CPU, memory by pod
3. **Database**: Connection pool, query latency (if pg_exporter added)

### Key Alerts

| Alert | Threshold | Severity |
|-------|-----------|----------|
| HighErrorRate | >5% for 5m | Critical |
| HighLatency | p95 >1s for 5m | Warning |
| APIDown | 0 healthy pods | Critical |
| PodRestarting | >3/hour | Warning |

## Recovery Procedures

See [docs/DISASTER_RECOVERY.md](docs/DISASTER_RECOVERY.md) for complete runbooks.

| Scenario | RTO | RPO | Recovery |
|----------|-----|-----|----------|
| Pod failure | <1m | 0 | Automatic (K8s) |
| Node failure | <5m | 0 | Automatic (ASG) |
| DB corruption | 30m | 1h | PITR restore |
| Region failure | 2-4h | 1h | DR failover |

## Security Checklist

See [docs/SECURITY.md](docs/SECURITY.md) for complete documentation.

- [x] Non-root containers
- [x] Read-only filesystem
- [x] Network policies
- [x] Secrets in AWS Secrets Manager
- [x] TLS via cert-manager
- [x] Container image scanning
- [x] IaC security scanning
- [x] SAST with Bandit
- [x] Secret detection with Gitleaks

## Contacts

| Role | Contact |
|------|---------|
| Author | DevOps Engineer |
| Repository | github.com/your-org/titanic-api |

---

*Generated for Senior DevOps Engineer Technical Assessment*
