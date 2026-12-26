# Validation record — 25 December 2026

Real execution of a guided portfolio lab. Results below distinguish observed evidence from items that were not independently tested.

| ID | Validation | Result / evidence |
|---|---|---|
| T01 | Local health, inventory and version | PASS — both containers healthy; six seed records |
| T02 | Automated lint, tests and PostgreSQL integration | PASS — required CI validate job succeeded; exact test count not recorded here |
| T03 | Persistent database volume | PASS — SRV-PERSIST remained after container recreation |
| T04 | Real container build and security gate | PASS — CI/CD security gate succeeded after correcting Trivy cache ownership |
| T05 | Deliberately failing PR blocked from merging | Not independently tested; required validation rule configured and observed on PR #3 |
| T06 | Corrected Pull Request | PASS — PR #1 CI green, merged to main |
| T07 | GHCR pull by SHA-256 digest | PASS — image pull and anonymous pull verified |
| T08 | AWS infrastructure and SSM | PASS — 16 resources created in us-east-2; bootstrap READY and both services installed; no inbound rules |
| T09 | OIDC and SSM deployment | PASS — approved CD deployment completed without stored AWS access keys |
| T10 | Staging releases | PASS — v1.0.0 and v1.1.0 healthy; v1.1.0 GHCR release digest verified |
| T11 | Controlled deployment failure and recovery | PASS — candidate smoke failed, automatic recovery restored healthy v1.0.0, failed deployment remained red |
| T12 | Basic secret checks | PASS — no matching sensitive paths in Git history or selected credential signatures in HEAD; not an exhaustive secret audit |
| T13 | AWS cleanup | PASS — 16 destroyed; empty Terraform state; tagged EC2/EBS/VPC/EIP and lab IAM/OIDC absent. Final credit balance is not established here |

## Recorded workflow executions

| Event | Evidence |
|---|---|
| Initial CD scan cleanup failure | [CD run](https://github.com/bcastilla115/docker-github-actions-cicd/actions/runs/51855220287) |
| Trivy permissions fix | [PR #1](https://github.com/bcastilla115/docker-github-actions-cicd/pull/1) |
| First successful GHCR publication | [CD run](https://github.com/bcastilla115/docker-github-actions-cicd/actions/runs/51856621480) |
| First staging deployment, v1.0.0 | [CD run](https://github.com/bcastilla115/docker-github-actions-cicd/actions/runs/51890793419) |
| Candidate v1.1.0 and recovery | [PR #3](https://github.com/bcastilla115/docker-github-actions-cicd/pull/3), [CD run and attempts](https://github.com/bcastilla115/docker-github-actions-cicd/actions/runs/51893015279) |

## Deployment trace

| Version | Commit | Verified outcome |
|---|---|---|
| Local dev | local | Healthy, persistent volume |
| 1.0.0 | 28e2fcb34132c26e1ea169c5fa69dd3587fd5207 | Deployed; recovered after controlled failure |
| 1.1.0 | 7577a264429f2f9b7768218eb37d912abfcae62e | First deployment failed by design; second attempt healthy and published release tag |

## Screenshots

- [Terraform apply](09-terraform-apply.png)
- [EC2 running](09a-ec2-instance-running.png)
- [EC2 bootstrap](10a-ec2-bootstrap-ready.png)
- [Manual staging approval](11a-staging-approval.png)
- [Successful staging pipeline](11-cd-staging-deployment.png)
- [Staging API verification](12a-staging-api-validation.png)
- [Rollback logs](13-rollback-success.png)
- [Recovery API validation](13a-rollback-api-validation.png)
- [Final version validation](13c-staging-v1.1.0-validation.png)
- [Terraform destruction](14-terraform-destroy.png)

The optional SSM port-forwarding browser demonstration was omitted. No zero-downtime or production-grade availability claim is made. The cleanup queries were scoped to the project and its dedicated IAM resources; billing may update later.
