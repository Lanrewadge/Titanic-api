# Security Documentation

## Overview

This document outlines the security controls implemented for the Titanic API.

## Security Controls

### 1. Container Security

| Control | Implementation |
|---------|----------------|
| Non-root user | Container runs as `appuser` (UID 1000) |
| Read-only filesystem | `readOnlyRootFilesystem: true` |
| No privilege escalation | `allowPrivilegeEscalation: false` |
| Dropped capabilities | All Linux capabilities dropped |
| Minimal base image | `python:3.11-slim` |
| Multi-stage build | Reduces attack surface, no build tools in production |

### 2. Kubernetes Security

| Control | Implementation |
|---------|----------------|
| Pod Security Standards | `restricted` policy enforced at namespace level |
| Network Policies | Database only accessible from API pods |
| Resource Quotas | CPU/Memory limits per namespace |
| RBAC | Minimal permissions via ServiceAccount |
| Secrets Management | External Secrets Operator with AWS Secrets Manager |
| Service Mesh Ready | Compatible with Istio/Linkerd for mTLS |

### 3. Network Security

| Control | Implementation |
|---------|----------------|
| TLS Termination | cert-manager with Let's Encrypt |
| Ingress Controller | NGINX with rate limiting |
| Network Policies | Deny-all default, explicit allow rules |
| VPC Isolation | Private subnets for EKS nodes and RDS |
| Security Groups | Minimal ingress/egress rules |

### 4. Secrets Management

| Secret Type | Storage |
|-------------|---------|
| Database credentials | AWS Secrets Manager |
| JWT signing key | AWS Secrets Manager |
| TLS certificates | Kubernetes Secrets (via cert-manager) |
| API keys | AWS Secrets Manager |

**Never stored in:**
- Git repository
- Environment files committed to source control
- Container images
- ConfigMaps

### 5. CI/CD Security

| Stage | Tools |
|-------|-------|
| Container Scanning | Trivy |
| Dependency Scanning | Trivy, Safety |
| IaC Scanning | Checkov |
| Secret Detection | Gitleaks, TruffleHog |
| SAST | Bandit |
| Image Signing | Cosign (recommended) |

### 6. AWS Security

| Control | Implementation |
|---------|----------------|
| IAM | Least privilege, IRSA for pod-level access |
| KMS | Encryption for S3, RDS, Secrets Manager |
| VPC | Private subnets, NAT Gateway, no direct internet access |
| Security Groups | Strict ingress/egress rules |
| CloudTrail | API audit logging |
| GuardDuty | Threat detection (recommended) |

## Security Checklist

### Pre-Deployment

- [ ] All secrets stored in AWS Secrets Manager
- [ ] Container image scanned with no CRITICAL vulnerabilities
- [ ] Terraform plan reviewed for security implications
- [ ] Network policies applied
- [ ] TLS certificates configured
- [ ] RBAC permissions minimal

### Post-Deployment

- [ ] Verify pods running as non-root
- [ ] Verify network policies blocking unauthorized traffic
- [ ] Verify secrets not exposed in logs
- [ ] Verify TLS working end-to-end
- [ ] Security scanning scheduled (weekly)

## Vulnerability Management

### Severity Levels

| Severity | Response Time | Action |
|----------|---------------|--------|
| Critical | 24 hours | Immediate patch, potential rollback |
| High | 7 days | Patch in next release |
| Medium | 30 days | Scheduled maintenance |
| Low | 90 days | Next major release |

### Reporting

Report security vulnerabilities to: security@example.com

## Compliance

### Implemented Controls

- **OWASP Top 10**: Input validation, SQL injection prevention (ORM), XSS prevention
- **CIS Benchmarks**: Docker and Kubernetes hardening
- **SOC 2**: Audit logging, access controls, encryption

### Audit Trail

All API requests are logged with:
- Timestamp
- Source IP
- User agent
- Request method and path
- Response status code
- Request duration

Logs are retained for 90 days in production.

## Incident Response

### Runbook

1. **Detection**: Alert triggered via Prometheus/Grafana
2. **Containment**: Scale down affected pods, enable maintenance mode
3. **Investigation**: Review logs, identify root cause
4. **Remediation**: Apply fix, deploy update
5. **Recovery**: Restore normal operations
6. **Post-mortem**: Document incident, update procedures

### Contacts

| Role | Contact |
|------|---------|
| Security Lead | security@example.com |
| On-Call DevOps | pagerduty.com/titanic-api |
| AWS Support | AWS Console |
