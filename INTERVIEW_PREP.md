# Interview Prep

## What I Built
Flask API → Production-ready with Docker, Kubernetes, CI/CD, Monitoring, Terraform, Security.

## Quick Answers

| Question | Answer |
|----------|--------|
| Why Kustomize? | Simpler than Helm, native to kubectl |
| How secrets? | AWS Secrets Manager + External Secrets Operator |
| If deployment fails? | Rolling update + automatic rollback |
| Scale 10x? | HPA scales pods, increase RDS size, add caching |

## File Purposes

| File/Folder | Purpose |
|-------------|---------|
| `Dockerfile` | Multi-stage build, ~150MB, non-root |
| `k8s/base/` | Core K8s manifests |
| `k8s/overlays/` | Environment configs (dev/staging/prod) |
| `terraform/` | AWS infra (VPC, EKS, RDS) |
| `.github/workflows/` | CI/CD pipelines |
| `monitoring/` | Prometheus, Grafana, Loki |

## Key Implementations

**Part 1 - Containers:** Multi-stage Dockerfile, docker-compose, hot-reload dev
**Part 2 - Kubernetes:** Deployment, HPA, PDB, NetworkPolicy, Kustomize overlays
**Part 3 - CI/CD:** GitHub Actions, multi-env deploy, manual prod approval
**Part 4 - Monitoring:** Prometheus metrics, Grafana dashboard, Alertmanager
**Part 5 - IaC:** Terraform for VPC, EKS, RDS, S3, IAM (IRSA)
**Part 6 - Security:** Non-root, network policies, secret scanning, TLS
**Part 7 - DR:** Daily backups to S3, RTO 30min, RPO 1hr

## Demo Commands

```bash
make dev                                    # Start locally
kubectl apply -k k8s/overlays/dev          # Deploy to K8s
kubectl port-forward svc/grafana 3000:3000 # Access Grafana
```

## Cleanup Before Submit

```bash
rm -rf minikube-linux-amd64 venv __pycache__ docs/*.Zone.Identifier
```
