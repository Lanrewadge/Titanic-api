.PHONY: help build run dev stop clean logs test lint

# Default target
help:
	@echo "Titanic API - Available Commands"
	@echo "================================="
	@echo "  make build    - Build Docker images"
	@echo "  make run      - Run production stack"
	@echo "  make dev      - Run development stack (hot-reload)"
	@echo "  make stop     - Stop all containers"
	@echo "  make clean    - Remove containers, volumes, and images"
	@echo "  make logs     - View container logs"
	@echo "  make test     - Run tests"
	@echo "  make lint     - Run linter"
	@echo "  make shell    - Open shell in API container"

# Build production image
build:
	docker-compose build

# Run production
run:
	docker-compose up -d
	@echo "API running at http://localhost:5000"

# Run development with hot-reload
dev:
	docker-compose -f docker-compose.yml -f docker-compose.dev.yml up --build
	@echo "Dev API running at http://localhost:5000"

# Stop containers
stop:
	docker-compose down

# Clean everything
clean:
	docker-compose down -v --rmi local
	docker system prune -f

# View logs
logs:
	docker-compose logs -f

# Run tests
test:
	docker-compose -f docker-compose.yml -f docker-compose.dev.yml run --rm api pytest

# Run linter
lint:
	docker-compose -f docker-compose.yml -f docker-compose.dev.yml run --rm api flake8 src/

# Shell access
shell:
	docker-compose exec api /bin/bash
