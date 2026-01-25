# Titanic API - Solution Documentation

## Architecture Diagram

```
                                    ┌─────────────────────────────────────────────────────────────┐
                                    │                        AWS Cloud                            │
                                    │  ┌───────────────────────────────────────────────────────┐  │
                                    │  │                         VPC                           │  │
                                    │  │                                                       │  │
    ┌──────────┐                    │  │  ┌─────────────┐    ┌─────────────────────────────┐  │  │
    │  Users   │◄───────────────────┼──┼──┤     ALB     │    │      Public Subnets         │  │  │
    └──────────┘        HTTPS       │  │  │  (Ingress)  │    │    (NAT Gateway, ALB)       │  │  │
                                    │  │  └──────┬──────┘    └─────────────────────────────┘  │  │
                                    │  │         │                                            │  │
    ┌──────────┐                    │  │         ▼                                            │  │
    │ GitHub   │─────CI/CD──────────┼──┼──►┌─────────────────────────────────────────────┐   │  │
    │ Actions  │                    │  │   │              EKS Cluster                     │   │  │
    └──────────┘                    │  │   │  ┌─────────────────────────────────────────┐ │   │  │
                                    │  │   │  │            Private Subnets              │ │   │  │
                                    │  │   │  │                                         │ │   │  │
                                    │  │   │  │  ┌───────────┐    ┌───────────┐        │ │   │  │
                                    │  │   │  │  │  Pod      │    │  Pod      │        │ │   │  │
                                    │  │   │  │  │ ┌───────┐ │    │ ┌───────┐ │        │ │   │  │
                                    │  │   │  │  │ │Titanic│ │    │ │Titanic│ │  HPA   │ │   │  │
                                    │  │   │  │  │ │  API  │ │◄──►│ │  API  │ │◄──────►│ │   │  │
                                    │  │   │  │  │ └───────┘ │    │ └───────┘ │        │ │   │  │
                                    │  │   │  │  └─────┬─────┘    └─────┬─────┘        │ │   │  │
                                    │  │   │  │        │                │              │ │   │  │
                                    │  │   │  └────────┼────────────────┼──────────────┘ │   │  │
                                    │  │   │           │                │                │   │  │
                                    │  │   │  ┌────────┴────────────────┴──────────┐     │   │  │
                                    │  │   │  │         Monitoring Namespace        │     │   │  │
                                    │  │   │  │  ┌──────────┐ ┌───────┐ ┌────────┐ │     │   │  │
                                    │  │   │  │  │Prometheus│ │Grafana│ │  Loki  │ │     │   │  │
                                    │  │   │  │  └──────────┘ └───────┘ └────────┘ │     │   │  │
                                    │  │   │  └────────────────────────────────────┘     │   │  │
                                    │  │   └─────────────────────────────────────────────┘   │  │
                                    │  │                          │                          │  │
                                    │  │  ┌───────────────────────┼───────────────────────┐  │  │
                                    │  │  │      Database Subnets │                       │  │  │
                                    │  │  │                       ▼                       │  │  │
                                    │  │  │              ┌─────────────────┐              │  │  │
                                    │  │  │              │  RDS PostgreSQL │              │  │  │
                                    │  │  │              │   (Multi-AZ)    │              │  │  │
                                    │  │  │              └─────────────────┘              │  │  │
                                    │  │  └───────────────────────────────────────────────┘  │  │
                                    │  └───────────────────────────────────────────────────────┘  │
                                    │                                                             │
                                    │  ┌─────────────────┐  ┌─────────────────┐  ┌────────────┐  │
                                    │  │ Secrets Manager │  │   S3 (Backups)  │  │    ECR     │  │
                                    │  └─────────────────┘  └─────────────────┘  └────────────┘  │
                                    └─────────────────────────────────────────────────────────────┘
```

## Project Structure

```
titanic-api/
├── src/                          # Application code
│   ├── app.py                    # Flask app factory with observability setup
│   ├── config.py                 # Environment configurations
│   ├── models/                   # SQLAlchemy models
│   │   └── person.py             # Passenger model
│   └── views/                    # API endpoints
│       └── people.py             # CRUD operations for passengers
├── tests/                        # Test suite
│   ├── conftest.py               # Pytest fixtures
│   └── test_app.py               # Unit tests
├── k8s/                          # Kubernetes manifests
│   ├── base/                     # Base Kustomize resources
│   │   ├── deployment.yaml       # API deployment
│   │   ├── service.yaml          # ClusterIP service
│   │   ├── configmap.yaml        # Non-sensitive configuration
│   │   ├── secret.yaml           # Sensitive data (template)
│   │   ├── hpa.yaml              # Horizontal Pod Autoscaler
│   │   ├── pdb.yaml              # Pod Disruption Budget
│   │   ├── networkpolicy.yaml    # Network isolation
│   │   ├── ingress.yaml          # Ingress with TLS
│   │   ├── database/             # PostgreSQL StatefulSet
│   │   ├── monitoring/           # Prometheus, Grafana, Alertmanager
│   │   └── security/             # cert-manager, external-secrets
│   └── overlays/                 # Environment-specific configs
│       ├── dev/                  # Development environment
│       ├── staging/              # Staging environment
│       └── production/           # Production environment
├── terraform/                    # Infrastructure as Code
│   ├── main.tf                   # VPC, EKS, RDS resources
│   ├── variables.tf              # Input variables
│   ├── outputs.tf                # Output values
│   ├── bootstrap/                # S3 backend setup
│   └── environments/             # Per-environment tfvars
├── monitoring/                   # Local monitoring stack
│   ├── prometheus/               # Prometheus config and rules
│   ├── grafana/                  # Dashboards and provisioning
│   └── loki/                     # Log aggregation config
├── .github/workflows/            # CI/CD pipelines
│   ├── ci.yml                    # Build, test, scan, push
│   ├── cd.yml                    # Multi-environment deployment
│   ├── pr-check.yml              # PR validation
│   └── security-scan.yml         # Weekly security scanning
├── docs/                         # Documentation
│   ├── SOLUTION.md               # This file
│   ├── SECURITY.md               # Security controls
│   └── DISASTER_RECOVERY.md      # Backup and recovery
├── Dockerfile                    # Multi-stage container build
├── docker-compose.yml            # Production compose
├── docker-compose.dev.yml        # Development overrides
├── Makefile                      # Development commands
└── requirements.txt              # Python dependencies
```

## Setup Instructions

### Local Development

```bash
# Clone repository
git clone https://github.com/PipeOpsHQ/titanic-api.git
cd titanic-api

# Start development environment (database auto-initializes)
make dev

# API available at http://localhost:5000
# Database exposed at localhost:5432

# Run tests
make test

# View logs
make logs
```

### Kubernetes Deployment

```bash
# Prerequisites: kubectl configured, kustomize installed

# Deploy to development
kubectl apply -k k8s/overlays/dev
kubectl get pods -n titanic-dev

# Deploy to staging
kubectl apply -k k8s/overlays/staging

# Deploy to production (after staging validation)
kubectl apply -k k8s/overlays/production
```

### Terraform Deployment

```bash
# 1. Bootstrap state backend (one-time)
cd terraform/bootstrap
terraform init
terraform apply
cd ..

# 2. Deploy infrastructure
terraform init -backend-config=environments/backend-dev.hcl
terraform plan -var-file=environments/dev.tfvars
terraform apply -var-file=environments/dev.tfvars

# 3. Configure kubectl
aws eks update-kubeconfig --name titanic-api-dev --region us-east-1
```

## Design Decisions and Trade-offs

### 1. Flask over FastAPI
**Decision**: Kept existing Flask framework instead of migrating to FastAPI.
**Rationale**:
- Assessment focuses on DevOps, not application rewrite
- Flask is production-proven and well-supported
- Added gunicorn for production serving (2 workers, 4 threads)

**Trade-off**: FastAPI would offer better async performance and automatic OpenAPI docs.

### 2. Kustomize over Helm
**Decision**: Used Kustomize for Kubernetes configuration management.
**Rationale**:
- Native kubectl support (`kubectl apply -k`)
- Simpler overlay-based customization
- No templating complexity
- Better GitOps compatibility

**Trade-off**: Helm offers better package management and release versioning.

### 3. AWS EKS over self-managed Kubernetes
**Decision**: Use managed EKS for Kubernetes cluster.
**Rationale**:
- Reduced operational overhead
- Automatic control plane updates
- Native AWS integrations (ALB, IAM, Secrets Manager)
- IRSA for pod-level AWS permissions

**Trade-off**: Higher cost than self-managed, vendor lock-in.

### 4. External Secrets over Sealed Secrets
**Decision**: Use External Secrets Operator with AWS Secrets Manager.
**Rationale**:
- Centralized secret management
- Automatic rotation support
- Audit trail via CloudTrail
- No encrypted secrets in Git

**Trade-off**: Requires AWS infrastructure, more complex setup.

### 5. Prometheus/Grafana over Datadog/New Relic
**Decision**: Self-hosted observability stack.
**Rationale**:
- No per-host licensing costs
- Full control over data retention
- Open source with large community
- Kubernetes-native service discovery

**Trade-off**: More operational overhead, no built-in APM.

### 6. Rolling Updates over Blue-Green
**Decision**: Use Kubernetes rolling update deployment strategy.
**Rationale**:
- Simpler implementation
- Lower resource requirements (no duplicate environment)
- Built into Kubernetes
- Combined with HPA for scaling during updates

**Trade-off**: Blue-green offers instant rollback and easier testing.

## Known Limitations

1. **Single Region Deployment**: Current Terraform deploys to single AWS region. Multi-region would require:
   - Cross-region RDS replication
   - Global Accelerator or Route 53 failover
   - Additional cost (~2x)

2. **No Service Mesh**: mTLS between services not implemented. For zero-trust:
   - Add Istio or Linkerd
   - Configure strict mTLS policies
   - Additional ~15% CPU overhead

3. **Manual Scaling Review**: HPA handles pod scaling, but cluster autoscaler requires separate setup for node scaling.

4. **No APM**: Distributed tracing configured but no APM backend deployed. Add Jaeger or Tempo for full tracing support.

5. **Database Connection Pooling**: No RDS Proxy configured. For high-concurrency:
   - Add RDS Proxy (~$50/month)
   - Configure connection limits in SQLAlchemy

## Future Improvements

1. **GitOps with ArgoCD**: Replace kubectl-based CD with ArgoCD for declarative deployments
2. **Canary Deployments**: Implement progressive rollouts with Flagger
3. **Multi-region Active-Active**: Deploy to multiple regions for global availability
4. **Database Read Replicas**: Add read replicas for read-heavy workloads
5. **Cost Optimization**: Implement Spot instances for non-critical workloads

## Cost Estimation (Monthly)

### Development Environment
| Resource | Specification | Cost |
|----------|---------------|------|
| EKS Cluster | 1 cluster | $73 |
| EC2 (Nodes) | 2x t3.medium | $60 |
| RDS PostgreSQL | db.t3.micro, 20GB | $15 |
| NAT Gateway | 1 AZ | $32 |
| S3 (Backups) | 10GB | $0.23 |
| Secrets Manager | 5 secrets | $2 |
| **Total** | | **~$182/month** |

### Staging Environment
| Resource | Specification | Cost |
|----------|---------------|------|
| EKS Cluster | 1 cluster | $73 |
| EC2 (Nodes) | 3x t3.medium | $90 |
| RDS PostgreSQL | db.t3.small, 50GB | $30 |
| NAT Gateway | 2 AZ | $64 |
| S3 (Backups) | 50GB | $1.15 |
| Secrets Manager | 5 secrets | $2 |
| **Total** | | **~$260/month** |

### Production Environment
| Resource | Specification | Cost |
|----------|---------------|------|
| EKS Cluster | 1 cluster | $73 |
| EC2 (Nodes) | 3x t3.large | $180 |
| RDS PostgreSQL | db.t3.medium, Multi-AZ, 100GB | $120 |
| NAT Gateway | 3 AZ | $96 |
| ALB | 1 load balancer | $22 |
| S3 (Backups) | 200GB + cross-region | $10 |
| Secrets Manager | 10 secrets | $4 |
| CloudWatch Logs | 50GB/month | $25 |
| **Total** | | **~$530/month** |

### Cost Optimization Strategies

1. **Reserved Instances**: 30-40% savings on EC2/RDS with 1-year commitment
2. **Spot Instances**: Use for non-critical workloads (dev nodes) for 60-70% savings
3. **Right-sizing**: Monitor and adjust instance sizes based on actual usage
4. **NAT Gateway Alternatives**: Consider NAT instances for dev (~$20/month savings)
5. **Scheduled Scaling**: Scale down dev/staging outside business hours

## Demo Instructions

### 1. Local Demo
```bash
# Start the application
make dev

# Wait for containers to be healthy
docker-compose ps

# Test endpoints
curl http://localhost:5000/health
curl http://localhost:5000/people

# Add a passenger
curl -X POST http://localhost:5000/people \
  -H "Content-Type: application/json" \
  -d '{"survived":1,"passengerClass":1,"name":"Demo User","sex":"male","age":30,"siblingsOrSpousesAboard":0,"parentsOrChildrenAboard":0,"fare":100}'

# Verify
curl http://localhost:5000/people
```

### 2. Kubernetes Demo
```bash
# Deploy to dev
kubectl apply -k k8s/overlays/dev

# Watch pods come up
kubectl get pods -n titanic-dev -w

# Port forward to test
kubectl port-forward svc/titanic-api 8080:80 -n titanic-dev

# Test
curl http://localhost:8080/health
```

### 3. CI/CD Demo
```bash
# Trigger CI by pushing to develop branch
git checkout develop
git push origin develop

# Watch GitHub Actions for CI pipeline
# - Lint, test, security scan
# - Build and push to GHCR
# - Deploy to dev environment

# For production, merge to main and approve deployment
```

### 4. Monitoring Demo
```bash
# Start monitoring stack
docker-compose -f monitoring/docker-compose.monitoring.yml up -d

# Access dashboards
# Grafana: http://localhost:3000 (admin/admin)
# Prometheus: http://localhost:9090
# Alertmanager: http://localhost:9093

# Generate some traffic
for i in {1..100}; do curl -s http://localhost:5000/health > /dev/null; done

# View metrics in Grafana dashboard "Titanic API Dashboard"
```

## Security Checklist

- [x] Multi-stage Dockerfile (no build tools in production)
- [x] Non-root container user (UID 1000)
- [x] Read-only root filesystem
- [x] All capabilities dropped
- [x] Pod Security Standards enforced (restricted)
- [x] Network policies isolate database
- [x] Secrets in AWS Secrets Manager (not Git)
- [x] TLS termination at ingress
- [x] Container image scanning (Trivy)
- [x] SAST scanning (Bandit)
- [x] Dependency scanning (Safety)
- [x] Secret detection (Gitleaks)
- [x] IaC scanning (Checkov)

## Contact

For questions about this implementation:
- Repository: https://github.com/PipeOpsHQ/titanic-api
- Documentation: See `/docs` directory
