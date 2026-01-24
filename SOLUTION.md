# Solution Overview

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│  GitHub Actions → GHCR → EKS (3 AZs) → RDS PostgreSQL      │
│                                                             │
│  Monitoring: Prometheus + Grafana + Alertmanager            │
│  Security: Network Policies + External Secrets + TLS        │
└─────────────────────────────────────────────────────────────┘
```

## Key Decisions

| Area | Choice | Rationale |
|------|--------|-----------|
| Container | Multi-stage, ~150MB | Small, secure, non-root |
| K8s | Kustomize | Simpler than Helm for this use case |
| CI/CD | GitHub Actions | Native integration, free |
| Monitoring | Prometheus/Grafana | Industry standard |
| IaC | Terraform | Multi-cloud, mature |
| Secrets | AWS Secrets Manager | No secrets in Git |

## Cost Estimate (Monthly)

| Environment | Total |
|-------------|-------|
| Dev | ~$207 |
| Staging | ~$257 |
| Production | ~$617 |

## Known Limitations

- Single region (DR requires manual failover)
- No service mesh (mTLS not implemented)
- Basic auth only

## Future Improvements

- GitOps with ArgoCD
- Multi-region active-active
- Service mesh (Istio)
