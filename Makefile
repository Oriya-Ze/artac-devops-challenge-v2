IMAGE := sentiment-api:local
VENV  := .venv
PY    := $(VENV)/bin/python

.PHONY: help install test build up down logs smoke scan lint tf-validate ci

help:
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  %-12s %s\n", $$1, $$2}'

install: ## Create venv, install deps and pre-commit hooks
	python3 -m venv $(VENV)
	$(VENV)/bin/pip install -r requirements.txt pre-commit
	$(VENV)/bin/pre-commit install

test: ## Run unit tests
	$(PY) -m pytest tests/ -v

build: ## Build the image
	docker compose build

up: ## Start the app and wait until healthy
	docker compose up -d --wait

down: ## Stop the app
	docker compose down

logs: ## Follow app logs
	docker compose logs -f

smoke: ## Start, check /ready and POST /predict, stop
	docker compose up -d --wait
	curl -fsS http://localhost:8080/ready && echo && \
	curl -fsS -X POST http://localhost:8080/predict \
	  -H 'Content-Type: application/json' -d '{"text": "I love this product"}' && echo; \
	rc=$$?; docker compose down; exit $$rc

scan: build ## Trivy scan, same settings as CI
	docker run --rm --network host \
	  -v /var/run/docker.sock:/var/run/docker.sock \
	  -v trivy-cache:/root/.cache \
	  -v $(CURDIR)/.trivyignore:/.trivyignore:ro \
	  aquasec/trivy:latest image --severity CRITICAL,HIGH --ignore-unfixed \
	  --exit-code 1 --ignorefile /.trivyignore $(IMAGE)

lint: ## Run all pre-commit hooks on all files
	$(VENV)/bin/pre-commit run --all-files

tf-validate: ## terraform validate for cert/ and prod/ (no backend access)
	for d in terraform/cert terraform/prod; do \
	  terraform -chdir=$$d init -backend=false -input=false >/dev/null && \
	  terraform -chdir=$$d validate || exit 1; \
	done

ci: test lint tf-validate scan smoke ## Everything CI does, locally
