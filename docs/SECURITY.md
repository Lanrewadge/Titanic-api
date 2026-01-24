# Security Controls

## Container Security
- Non-root user (UID 10000)
- Read-only filesystem
- Dropped Linux capabilities
- No privilege escalation

## Network Security
- Network policies (zero-trust)
- TLS via cert-manager
- Database in private subnet

## Secret Management
- AWS Secrets Manager
- External Secrets Operator
- No hardcoded credentials

## Scanning (CI/CD)
| Tool | Purpose |
|------|---------|
| Trivy | Container vulnerabilities |
| Checkov | IaC security |
| Bandit | Python SAST |
| Gitleaks | Secret detection |

## Checklist
- [x] Non-root containers
- [x] Network policies
- [x] Secrets encrypted
- [x] TLS enabled
- [x] Image scanning
- [x] SAST scanning
