# Containerized Python FastAPI API with GitHub Actions CI/CD Pipeline

I'm rebuilding this project. v1 was a Flask app deployed on an AWS EC2 instance provisioned with Terraform. v2 moves to FastAPI + Postgres, deploys on my homelab k3s cluster, and runs more checks in the pipeline.

v2 is a work in progress. What v1 did is documented further down.

## v2 (in progress)

### Done

- Migrated from Flask to FastAPI
- Split dependencies into `requirements.txt` (runtime, the only file installed in the image) and `requirements-dev.txt` (tests and CI tools), pinned to exact versions
- Pinned all GitHub Actions to commit SHAs
- Removed Terraform and the EC2 deployment

### Pipeline

The pipeline triggers on every push and pull request to master.

It runs:
- Dependency vulnerability scanning with pip-audit
- Linting and format check with Ruff
- Type checking with mypy
- Unit testing with PyTest, fails under 80% coverage
- Static application security testing (SAST) with Semgrep

### Semgrep findings

| Finding | File | Severity | Resolution |
|---|---|---|---|
| Dependabot has no cooldown period | `dependabot.yml` | Blocking | Added `cooldown: default-days: 7` |
| Actions referenced by mutable tags (`@v5`, `@master`) | `ci.yaml` | Blocking | Pinned to full commit SHAs |

### To do

- Postgres
- Docker image build, Trivy scan and push to GHCR
- Deployment on the homelab k3s cluster
- Secret scanning with gitleaks

## v1 (old version)

![](pipeline_diagram.png)

### Pipeline

The pipeline triggered on every push to master.

It automated the following, in order:
- Unit testing with PyTest
- Static application security testing (SAST) with Semgrep
- Docker image build
- Image vulnerability scanning with Trivy
- Image push to Docker Hub
- Scanning IaC files for misconfigurations with Checkov
- Infrastructure provisioning with Terraform
- Deployment on an EC2 instance

### Semgrep (SAST)

| Finding | File | Severity | Resolution |
|---|---|---|---|
| Flask debug mode enabled | `app.py` | Blocking | `debug=False` |
| Hardcoded `host="0.0.0.0"` | `app.py` | Blocking | Replaced with env var |
| Container running as root | `Dockerfile` | Blocking | Added non-root user `appuser` |

***Note :** Changed base image from python:3.11-slim (Debian-based) to python:3.11-alpine (lightweight) to avoid Debian package CVEs.*

### Trivy (Image Scanning)

| CVE | Package | Severity | Resolution |
|---|---|---|---|
| CVE-2025-69720 | ncurses | HIGH | No fix available, suppressed with `ignore-unfixed: true` |
| CVE-2026-29111 | systemd | HIGH | No fix available, suppressed with `ignore-unfixed: true` |
| CVE-2026-22184 | zlib | HIGH | Fixed via `apk upgrade` |
| CVE-2026-24049 | wheel | HIGH | Fixed via `pip install --upgrade wheel` |
| CVE-2026-23949 | jaraco.context | HIGH | Fixed via `pip install --upgrade setuptools` |

### Infrastructure misconfig findings

File : `main.tf`

| Rule | Description | Resolution |
|------|-------------|------------|
| CKV_AWS_135 | Ensure that EC2 is EBS optimized | ebs_optimized = true  |
| CKV_AWS_126 | Ensure that detailed monitoring is enabled for EC2 instances | monitoring = true |
| CKV_AWS_8 | Ensure all data stored in the Launch configuration or instance Elastic Blocks Store is securely encrypted |root_block_device { encrypted = true }|
| CKV_AWS_79 | Ensure Instance Metadata Service Version 1 is not enabled | metadata_options { http_tokens = "required" } |
| CKV_AWS_23 | Ensure every security group and rule has a description | Added descriptions |
| CKV_AWS_24 | Ensure no security groups allow ingress from 0.0.0.0:0 to port 22 | Skipped with `#checkov:skip=CKV_AWS_24: "skip"` |
| CKV_AWS_382 | Ensure no security groups allow egress from 0.0.0.0:0 to port -1 | Skipped with `#checkov:skip=CKV_AWS_382: "skip"` |
| CKV_AWS_260 | Ensure no security groups allow ingress from 0.0.0.0:0 to port 80 | Skipped with `#checkov:skip=CKV_AWS_260: "skip"` |

The last three were never fixed before the AWS infrastructure was removed. In production they would need:

`CKV_AWS_24` : Restrict to known IPs, or use SSM Session Manager

`CKV_AWS_382` : Restrict egress only to what the app needs (e.g. to call APIs...)

`CKV_AWS_260` : Either force HTTPS only, or keep HTTP but restrict to known IPs
