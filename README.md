# Automated Application Delivery Pipeline

**DevOps Junior portfolio · Docker + GitHub Actions · AWS staging**

A minimal read-only IT inventory API simulates software supplied by a development team. The project focuses on containerization, automated validation, image distribution, deployment and recovery, not advanced application development. All inventory data is synthetic.

> Status: initial implementation prepared with assistance. Real Docker, GitHub Actions, AWS deployment and live rollback evidence are pending. See [validation record](docs/evidence/validation.md).

## Architecture

![End-to-end architecture](docs/diagrams/architecture.png)

PRs are validated. Main is revalidated and its scanned image is published to GHCR. After staging approval, GitHub obtains temporary AWS credentials through OIDC and requests deployment via SSM. Compose replaces the API with its immutable digest while retaining PostgreSQL data. No EC2 inbound port is opened.

- [Network diagram](docs/diagrams/network.png)
- [Pipeline and rollback diagram](docs/diagrams/pipeline.png)
- [Implementation guide (Spanish)](docs/runbooks/implementation.md)
- [Operations and cleanup (Spanish)](docs/runbooks/operations.md)
- [Technical decisions](docs/decisions.md)
- [Troubleshooting](docs/troubleshooting/README.md)
- [Interview guide](docs/GUIA_ENTREVISTA.md)

## Stack

Python 3.12, FastAPI, PostgreSQL 16, Docker, Compose, pytest, Ruff, Trivy, GitHub Actions, GHCR, Terraform, EC2, IAM OIDC, Systems Manager and Bash. One staging instance, no production HA or public endpoint.

## Local quick start

Docker Desktop with Linux containers and Compose v2 required. PowerShell (inside repository):

~~~powershell
Copy-Item .env.example .env
# Edit .env and choose a local-only password.
docker compose up -d --build
docker compose ps
Invoke-RestMethod http://127.0.0.1:8000/health
Invoke-RestMethod http://127.0.0.1:8000/assets
Invoke-RestMethod http://127.0.0.1:8000/version
~~~

Open http://127.0.0.1:8000. Preserve database volume with docker compose down (never down -v unless deliberately deleting local data).

Run Python and script tests in WSL/Linux:

~~~bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements-dev.txt
python -m ruff check app tests
python -m pytest -q
~~~

Two PostgreSQL integration tests require a disposable test database and RUN_DB_TESTS=1; CI supplies it. Never run against a business database.

## CI/CD

- CI / validate: PR to main. Lint, test PostgreSQL and scripts, build and smoke candidate, scan fixable HIGH/CRITICAL vulnerabilities. No AWS or package-writing permissions.
- CD / publish: main only, repeat checks, build once, scan and push the same image, export digest.
- CD / deploy-staging: only when STAGING_ENABLED=true and staging is approved. Short-lived OIDC credentials, remote SSM execution and health verification. Candidate rollback leaves failed job red.
- CD / release-tag: optional version alias after successful staging; same digest, no rebuild.
- GHCR package visibility is separate; public package required for anonymous pull.

## Infrastructure and cleanup

Follow the implementation guide before Terraform. Review budget, verified AMI, OIDC subject, protected environment and Terraform plan before creating resources. No permanent AWS keys in GitHub. After testing, disable deployment, verify SSM idle, review and destroy lab resources; preserve unrelated IAM providers.

## Definition of done

Failed PR blocked; two healthy releases deployed; controlled candidate failure recovers previous digest; volume persists; evidence and cleanup recorded. Do not claim production availability or advanced Python expertise.
