# Titanic API - DevOps Assessment

Production-ready Flask API with containerization, Kubernetes, CI/CD, monitoring, and AWS infrastructure.

## Quick Start

```bash
# With Docker
make dev
# Access: http://localhost:5000

# Without Docker
pip install -r requirements.txt
DATABASE_URL=postgresql+psycopg2://titanic:titanic_secret@127.0.0.1:5432/titanic python run.py
```

## Project Structure

```
├── src/                 # Flask application
├── k8s/                 # Kubernetes manifests (Kustomize)
├── terraform/           # AWS infrastructure (EKS, RDS, VPC)
├── .github/workflows/   # CI/CD pipelines
├── monitoring/          # Prometheus, Grafana, Loki
└── docs/                # Documentation
```

## Deployment

```bash
# Kubernetes
kubectl apply -k k8s/overlays/production

# Terraform
cd terraform && terraform apply -var-file=environments/production.tfvars
```

## API Endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/health` | Health check |
| GET | `/metrics` | Prometheus metrics |
| GET/POST | `/people` | List/Create passengers |
| GET/PUT/DELETE | `/people/<id>` | CRUD by ID |

## Documentation

- [SOLUTION.md](SOLUTION.md) - Architecture & decisions
- [docs/SECURITY.md](docs/SECURITY.md) - Security controls
- [docs/DISASTER_RECOVERY.md](docs/DISASTER_RECOVERY.md) - Backup procedures
