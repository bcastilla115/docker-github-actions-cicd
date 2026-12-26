# Automated Application Delivery Pipeline

**DevOps portfolio | Docker · GitHub Actions · Terraform · AWS**

A guided DevOps lab for an internal IT asset inventory application. The goal is to replace manual delivery with a repeatable pipeline that validates, packages, publishes and deploys a small read-only application. The Python API is a simple demonstration workload; this project focuses on infrastructure and software delivery rather than advanced application development. All inventory records are synthetic.

**Status:** implemented and validated on 25 December 2026. AWS staging infrastructure was subsequently destroyed and resource cleanup verified. GHCR images and workflow history remain available.

## Architecture

![End-to-end architecture](docs/diagrams/architecture.png)

- Pull requests require a successful CI check before merging into the protected main branch.
- Main triggers a new validation, build, scan and push to GitHub Container Registry (GHCR).
- A manually approved staging job authenticates to AWS using OIDC and temporary credentials, then uses SSM Run Command to deploy the immutable image digest.
- Docker Compose runs FastAPI and PostgreSQL on one EC2 instance. The application binds only to loopback and PostgreSQL is not exposed to the internet.
- A failed candidate is replaced with the previous verified image and configuration. The CD run remains failed even after successful recovery.

[Network diagram](docs/diagrams/network.png) · [Pipeline and rollback diagram](docs/diagrams/pipeline.png)

## Technology stack

Docker, Docker Compose, Git, GitHub Actions, Ruff, pytest, Trivy, GHCR, Terraform, AWS EC2, IAM/OIDC, Systems Manager, Bash, Python/FastAPI and PostgreSQL.

## Results

| Validation | Observed result |
|---|---|
| Local containers and database persistence | Passed; a new record survived container recreation |
| CI and branch protection | PR validation passed; required check configured |
| Security scanning | Passed the configured gate for fixable HIGH/CRITICAL vulnerabilities |
| Image delivery | GHCR pull by digest, including anonymous access, succeeded |
| AWS staging | 16 Terraform resources created; EC2 and SSM online in us-east-2 |
| Initial deployment | v1.0.0 deployed and API healthy |
| Controlled failure | v1.1.0 failed staging smoke checks; automatic rollback restored v1.0.0 |
| Recovery and update | v1.1.0 deployed successfully; release tag verified |
| Cleanup | 16 resources destroyed; no matching active EC2, EBS, VPC, EIP or lab IAM/OIDC resources found |

![Successful staging deployment](docs/evidence/11-cd-staging-deployment.png)

[Validation record and pipeline links](docs/evidence/validation.md) · [Troubleshooting and incidents](docs/troubleshooting/README.md)

## CI/CD workflow

| Workflow/job | Trigger and responsibility |
|---|---|
| CI / validate | Pull request to main: lint, automated tests with disposable PostgreSQL, build, smoke and security scan |
| CD / publish | Push to main: repeat checks, build, scan and publish validated image with SHA tag and digest |
| CD / deploy-staging | Enabled and manually approved: short-lived AWS credentials via OIDC, SSM deployment and smoke tests |
| CD / release-tag | Optional: promote the verified digest after a successful staging deployment |

The package is public for anonymous pulls. A release tag is not proof of production readiness; the digest identifies the exact tested image.

## Run the application locally

Docker with Linux containers and Docker Compose are required. From the repository root in PowerShell:

~~~powershell
Copy-Item .env.example .env
# Set a local-only password in .env before starting.
docker compose up -d --build
docker compose ps
Invoke-RestMethod http://127.0.0.1:8000/health
Invoke-RestMethod http://127.0.0.1:8000/assets
Invoke-RestMethod http://127.0.0.1:8000/version
~~~

Open http://127.0.0.1:8000. Use `docker compose down` to remove containers without deleting the database volume. Avoid `down -v` unless intentionally removing test data.

## AWS staging

The lab used Ohio (us-east-2), one t3.small instance, 20 GiB encrypted gp3 storage, a dedicated VPC and subnet, Internet Gateway, an outbound-only security group, IAM roles and a dedicated GitHub OIDC provider. Access was verified through SSM shell, without SSH or public inbound rules.

The staging environment is no longer running. Deployment is disabled to prevent attempts against destroyed resources. Review the runbooks, budget, current AMI, permissions and Terraform plan before recreating the infrastructure.

- [Implementation runbook](docs/runbooks/implementation.md)
- [Operations and cleanup](docs/runbooks/operations.md)
- [Technical decisions](docs/decisions.md)

## Scope and limitations

This is a single-instance laboratory, not a production or high-availability platform. The controlled rollback demonstrates application recovery, not zero downtime, database recovery or disaster recovery. No public application endpoint, Kubernetes, managed database or load balancer is required. The work was guided and validated through actual deployments, troubleshooting and recorded evidence.
