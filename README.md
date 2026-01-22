# Titanic API

A production-ready REST API for Titanic passenger data, built with Flask and deployed on Kubernetes.

## Quick Start

### Prerequisites

- Docker and Docker Compose
- Make (optional, for convenience commands)

### Run Locally (Recommended)

The fastest way to get started:

```bash
# Clone the repository
git clone https://github.com/PipeOpsHQ/titanic-api.git
cd titanic-api

# Start the application (database auto-initializes)
make dev

# Or without Make:
docker-compose -f docker-compose.yml -f docker-compose.dev.yml up --build
```

The API will be available at http://localhost:5000

### Available Make Commands

```bash
make help     # Show all available commands
make dev      # Run development stack with hot-reload
make run      # Run production stack
make test     # Run tests
make lint     # Run linter
make logs     # View container logs
make stop     # Stop all containers
make clean    # Remove containers, volumes, and images
make shell    # Open shell in API container
```

## API Endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/` | Welcome message and health status |
| GET | `/health` | Health check endpoint |
| GET | `/ready` | Readiness check (includes DB connectivity) |
| GET | `/people` | List all passengers |
| GET | `/people/<uuid>` | Get passenger by ID |
| POST | `/people` | Add new passenger |
| PUT | `/people/<uuid>` | Update passenger |
| DELETE | `/people/<uuid>` | Delete passenger |

### Example Requests

```bash
# Check API health
curl http://localhost:5000/health

# List all passengers
curl http://localhost:5000/people

# Add a new passenger
curl -X POST http://localhost:5000/people \
  -H "Content-Type: application/json" \
  -d '{
    "survived": 1,
    "passengerClass": 1,
    "name": "Mr. John Smith",
    "sex": "male",
    "age": 35.0,
    "siblingsOrSpousesAboard": 0,
    "parentsOrChildrenAboard": 0,
    "fare": 50.00
  }'

# Get a specific passenger
curl http://localhost:5000/people/<uuid>

# Update a passenger
curl -X PUT http://localhost:5000/people/<uuid> \
  -H "Content-Type: application/json" \
  -d '{"age": 36.0}'

# Delete a passenger
curl -X DELETE http://localhost:5000/people/<uuid>
```

## Project Structure

```
titanic-api/
├── src/                    # Application source code
│   ├── app.py              # Flask application factory
│   ├── config.py           # Configuration classes
│   ├── models/             # Database models
│   └── views/              # API endpoints
├── tests/                  # Test suite
├── k8s/                    # Kubernetes manifests
│   ├── base/               # Base Kustomize resources
│   └── overlays/           # Environment-specific overlays
├── terraform/              # Infrastructure as Code
│   ├── main.tf             # Main Terraform configuration
│   ├── bootstrap/          # State backend setup
│   └── environments/       # Environment-specific vars
├── monitoring/             # Observability stack
│   ├── prometheus/         # Prometheus configuration
│   ├── grafana/            # Grafana dashboards
│   └── loki/               # Log aggregation
├── .github/workflows/      # CI/CD pipelines
├── docker-compose.yml      # Production Docker Compose
├── docker-compose.dev.yml  # Development overrides
├── Dockerfile              # Multi-stage container build
└── Makefile                # Development commands
```

## Development

### Running Tests

```bash
# Run all tests
make test

# Run with coverage
docker-compose -f docker-compose.yml -f docker-compose.dev.yml run --rm api pytest --cov=src
```

### Code Quality

```bash
# Run linter
make lint

# Format code
docker-compose -f docker-compose.yml -f docker-compose.dev.yml run --rm api black src/
```

### Local Development (without Docker)

If you prefer running without Docker:

```bash
# Create virtual environment
python -m venv venv
source venv/bin/activate  # Linux/Mac
# or: venv\Scripts\activate  # Windows

# Install dependencies
pip install -r requirements.txt

# Start PostgreSQL (required)
docker run -d --name titanic-db \
  -e POSTGRES_USER=titanic \
  -e POSTGRES_PASSWORD=titanic_secret \
  -e POSTGRES_DB=titanic \
  -p 5432:5432 \
  -v $(pwd)/titanic.sql:/docker-entrypoint-initdb.d/init.sql \
  postgres:15-alpine

# Run the application
DATABASE_URL=postgresql+psycopg2://titanic:titanic_secret@localhost:5432/titanic python run.py
```

## Deployment

### Kubernetes

```bash
# Deploy to development
kubectl apply -k k8s/overlays/dev

# Deploy to staging
kubectl apply -k k8s/overlays/staging

# Deploy to production
kubectl apply -k k8s/overlays/production
```

### Terraform (AWS)

```bash
cd terraform

# Initialize (first time only)
cd bootstrap && terraform init && terraform apply && cd ..

# Deploy infrastructure
terraform init -backend-config=environments/backend-dev.hcl
terraform plan -var-file=environments/dev.tfvars
terraform apply -var-file=environments/dev.tfvars
```

## Documentation

- [SOLUTION.md](docs/SOLUTION.md) - Architecture, design decisions, and cost estimates
- [SECURITY.md](docs/SECURITY.md) - Security controls and compliance
- [DISASTER_RECOVERY.md](docs/DISASTER_RECOVERY.md) - Backup and recovery procedures

## Monitoring

Access monitoring dashboards (when running monitoring stack):

- **Grafana**: http://localhost:3000 (admin/admin)
- **Prometheus**: http://localhost:9090
- **Alertmanager**: http://localhost:9093

```bash
# Start monitoring stack
docker-compose -f monitoring/docker-compose.monitoring.yml up -d
```

## Environment Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `DATABASE_URL` | PostgreSQL connection string | Required |
| `FLASK_ENV` | Environment (development/production) | development |
| `FLASK_DEBUG` | Enable debug mode | 0 |
| `OTEL_EXPORTER_OTLP_ENDPOINT` | OpenTelemetry collector endpoint | - |

## License

MIT

[Flask]: http://flask.pocoo.org/
