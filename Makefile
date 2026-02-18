# =============================================================================
# Makefile for Secure API Platform
# =============================================================================
# Common operations for development, testing, and deployment
#
# Usage:
#   make help           - Show available commands
#   make install        - Install all dependencies
#   make test           - Run tests
#   make build          - Build Docker image
#   make deploy         - Deploy to Kubernetes

.PHONY: help
help: ## Show this help message
	@echo 'Usage: make [target]'
	@echo ''
	@echo 'Available targets:'
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-20s\033[0m %s\n", $$1, $$2}'

# =============================================================================
# Development
# =============================================================================

.PHONY: install
install: ## Install Python dependencies
	cd microservice && pip install -r requirements.txt
	cd microservice && pip install -r requirements-dev.txt

.PHONY: install-prod
install-prod: ## Install only production dependencies
	cd microservice && pip install -r requirements.txt

.PHONY: format
format: ## Format code with black and isort
	cd microservice && black app/ tests/
	cd microservice && isort app/ tests/

.PHONY: lint
lint: ## Run code linters
	cd microservice && flake8 app/ tests/ --max-line-length=100
	cd microservice && pylint app/ --max-line-length=100
	cd microservice && mypy app/

.PHONY: security-check
security-check: ## Run security checks
	cd microservice && bandit -r app/
	cd microservice && safety check

# =============================================================================
# Testing
# =============================================================================

.PHONY: test
test: ## Run unit tests
	cd microservice && pytest tests/ -v

.PHONY: test-coverage
test-coverage: ## Run tests with coverage report
	cd microservice && pytest tests/ --cov=app --cov-report=html --cov-report=term

.PHONY: test-watch
test-watch: ## Run tests in watch mode
	cd microservice && pytest-watch tests/

# =============================================================================
# Docker
# =============================================================================

.PHONY: build
build: ## Build Docker image
	docker build -t user-service:latest microservice/

.PHONY: build-no-cache
build-no-cache: ## Build Docker image without cache
	docker build --no-cache -t user-service:latest microservice/

.PHONY: run-docker
run-docker: ## Run Docker container locally
	docker run -p 5000:5000 \
		-e JWT_SECRET_KEY=$$(openssl rand -hex 32) \
		-v $$(pwd)/data:/app/data \
		user-service:latest

.PHONY: docker-compose-up
docker-compose-up: ## Start services with docker-compose
	docker-compose up -d

.PHONY: docker-compose-down
docker-compose-down: ## Stop docker-compose services
	docker-compose down

# =============================================================================
# Kubernetes
# =============================================================================

.PHONY: k8s-namespace
k8s-namespace: ## Create Kubernetes namespace
	kubectl create namespace api-platform --dry-run=client -o yaml | kubectl apply -f -

.PHONY: k8s-secret
k8s-secret: ## Create Kubernetes secret for JWT
	@echo "Creating Kubernetes secret with random JWT key..."
	kubectl create secret generic user-service-secret \
		--from-literal=jwt-secret=$$(openssl rand -hex 32) \
		--namespace=api-platform \
		--dry-run=client -o yaml | kubectl apply -f -

.PHONY: deploy-user-service
deploy-user-service: ## Deploy user service using Helm
	helm upgrade --install user-service ./helm/user-service \
		--namespace api-platform \
		--create-namespace \
		--set image.tag=latest \
		--set secrets.existingSecret=user-service-secret

.PHONY: deploy-kong
deploy-kong: ## Deploy Kong Gateway using Helm
	helm upgrade --install kong ./helm/kong \
		--namespace api-platform \
		--create-namespace

.PHONY: deploy-all
deploy-all: k8s-namespace k8s-secret deploy-user-service deploy-kong ## Deploy entire platform
	@echo "Deployment complete!"
	@echo "Get Kong LoadBalancer IP:"
	@echo "  kubectl get svc -n api-platform"

.PHONY: undeploy-all
undeploy-all: ## Remove all deployments
	helm uninstall user-service -n api-platform || true
	helm uninstall kong -n api-platform || true
	kubectl delete namespace api-platform || true

# =============================================================================
# Monitoring & Debugging
# =============================================================================

.PHONY: logs-user-service
logs-user-service: ## Show user service logs
	kubectl logs -f -l app.kubernetes.io/name=user-service -n api-platform

.PHONY: logs-kong
logs-kong: ## Show Kong logs
	kubectl logs -f -l app=kong -n api-platform

.PHONY: port-forward-user-service
port-forward-user-service: ## Port forward to user service
	kubectl port-forward -n api-platform svc/user-service 5000:80

.PHONY: port-forward-kong
port-forward-kong: ## Port forward to Kong
	kubectl port-forward -n api-platform svc/kong-kong-proxy 8000:80

.PHONY: describe-user-service
describe-user-service: ## Describe user service deployment
	kubectl describe deployment user-service -n api-platform

.PHONY: get-pods
get-pods: ## List all pods in api-platform namespace
	kubectl get pods -n api-platform

.PHONY: get-all
get-all: ## List all resources in api-platform namespace
	kubectl get all -n api-platform

# =============================================================================
# Testing API
# =============================================================================

.PHONY: test-api-local
test-api-local: ## Test API endpoints (local)
	./scripts/test-api.sh http://localhost:8000

.PHONY: test-api-k8s
test-api-k8s: ## Test API endpoints (Kubernetes)
	@KONG_URL=$$(kubectl get svc kong-kong-proxy -n api-platform -o jsonpath='{.status.loadBalancer.ingress[0].ip}') && \
	./scripts/test-api.sh http://$$KONG_URL

# =============================================================================
# Terraform
# =============================================================================

.PHONY: tf-init
tf-init: ## Initialize Terraform
	cd terraform && terraform init

.PHONY: tf-plan
tf-plan: ## Show Terraform plan
	cd terraform && terraform plan

.PHONY: tf-apply
tf-apply: ## Apply Terraform configuration
	cd terraform && terraform apply

.PHONY: tf-destroy
tf-destroy: ## Destroy Terraform resources
	cd terraform && terraform destroy

# =============================================================================
# Cleanup
# =============================================================================

.PHONY: clean
clean: ## Clean up temporary files
	find . -type d -name __pycache__ -exec rm -rf {} + 2>/dev/null || true
	find . -type f -name '*.pyc' -delete
	find . -type f -name '*.pyo' -delete
	find . -type d -name '*.egg-info' -exec rm -rf {} + 2>/dev/null || true
	find . -type d -name '.pytest_cache' -exec rm -rf {} + 2>/dev/null || true
	find . -type d -name 'htmlcov' -exec rm -rf {} + 2>/dev/null || true
	find . -type f -name '.coverage' -delete

.PHONY: clean-docker
clean-docker: ## Clean up Docker images and containers
	docker system prune -f

# =============================================================================
# Git Hooks
# =============================================================================

.PHONY: install-hooks
install-hooks: ## Install git pre-commit hooks
	cd microservice && pre-commit install

.PHONY: run-hooks
run-hooks: ## Run pre-commit hooks on all files
	cd microservice && pre-commit run --all-files

# =============================================================================
# Quick Start
# =============================================================================

.PHONY: quick-start
quick-start: install build deploy-all ## Quick start: install, build, and deploy everything
	@echo ""
	@echo "==================================="
	@echo "Quick Start Complete!"
	@echo "==================================="
	@echo ""
	@echo "Next steps:"
	@echo "  1. Get Kong URL: kubectl get svc -n api-platform"
	@echo "  2. Test API: make test-api-k8s"
	@echo "  3. View logs: make logs-user-service"
	@echo ""

.DEFAULT_GOAL := help
