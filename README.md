# Secure Automated Global Content Delivery Architecture via CloudFront OAC & IaC Terraform

![Terraform](https://img.shields.io/badge/Terraform-1.15.3-7B42BC?style=flat-square&logo=terraform&logoColor=white)
![AWS](https://img.shields.io/badge/AWS-Cloud-FF9900?style=flat-square&logo=amazonaws&logoColor=white)
![GitHub Actions](https://img.shields.io/badge/GitHub_Actions-CI%2FCD-2088FF?style=flat-square&logo=githubactions&logoColor=white)
![HCP Terraform](https://img.shields.io/badge/HCP_Terraform-Remote_Backend-7B42BC?style=flat-square&logo=terraform&logoColor=white)
![Status](https://img.shields.io/badge/Status-Active-28a745?style=flat-square)

> A production-grade, fully automated infrastructure pipeline that delivers static web application content globally and securely using Amazon CloudFront with Origin Access Control (OAC) over a private S3 bucket origin, provisioned entirely through Terraform IaC and orchestrated via GitHub Actions CI/CD.

---

## Table of Contents

1. [Overview](#1-overview)
2. [Architecture](#2-architecture)
3. [Tech Stack](#3-tech-stack)
4. [Features](#4-features)
5. [Repository Structure](#5-repository-structure)
6. [CI/CD Pipeline](#6-cicd-pipeline)
7. [Security Design](#7-security-design)
8. [Verified Tests](#8-verified-tests)
9. [Future Improvements](#9-future-improvements)

---

## 1. Overview

This project implements a production-grade, fully automated infrastructure pipeline for secure static web application delivery at global scale using Amazon Web Services. The architecture provisions an Amazon S3 private bucket as the content origin, integrated with Amazon CloudFront via Origin Access Control (OAC) to enforce signed, encrypted content delivery exclusively through the CloudFront distribution, eliminating any direct public exposure of the S3 bucket.

All cloud infrastructure is defined, versioned, and provisioned entirely as Infrastructure as Code using HashiCorp Terraform, with HCP Terraform serving as the remote cloud backend — for secure state storage, state locking, and consistent execution. A GitHub Actions CI/CD pipeline automates the complete deployment lifecycle — triggering Terraform plan and apply workflows on infrastructure changes and synchronizing updated web content to S3 — driven entirely by Git-based source control events with zero manual intervention. IAM configurations adhere strictly to the principle of least privilege, with a dedicated project IAM user scoped exclusively to the required S3 and CloudFront operations, minimizing the attack surface across all service boundaries.

---

## 2. Architecture

### Architecture Diagram

![Architecture — Secure Automated Global Content Delivery](assets/architecture.svg)

### How It Works

1. Developer writes workflow code, infrastructure code (Terraform), and application code (HTML/CSS/JS) locally in WSL Ubuntu and pushes to the GitHub repository.
2. GitHub Actions CI/CD pipeline triggers automatically on push to `main`, executing `terraform init`, `terraform plan`, and `terraform apply` against the HCP Terraform remote backend.
3. Terraform provisions all AWS infrastructure — S3 bucket, CloudFront distribution with OAC, and the associated bucket policy.
4. GitHub Actions syncs the web application files to the private S3 bucket and triggers a CloudFront cache invalidation.
5. End users worldwide access the application exclusively through the CloudFront HTTPS endpoint — the S3 bucket remains fully private and inaccessible directly from the internet.

### Key Design Decisions

- **CloudFront with OAC over S3 Static Website Hosting** — S3 static website hosting requires the bucket to be publicly accessible over the internet, directly exposing the origin with no CDN-layer access control. This architecture instead adopts CloudFront with OAC, keeping the S3 bucket fully private and designating CloudFront as the sole authorized gateway — signing every origin request via SigV4 to ensure only the specified distribution can retrieve bucket content.

- **HCP Terraform remote backend** — Centralizes state management with state locking, preventing concurrent apply conflicts and enabling team-safe operations.

- **CLI-driven HCP Terraform workflow** — Allows local `terraform plan` execution before CI/CD triggers, giving full control and visibility over planned infrastructure changes.

- **Scoped IAM policy post-provisioning** — IAM permissions are initially broad enough to provision resources, then tightened to reference specific resource ARNs (S3 bucket, CloudFront distribution) after deployment.

---

## 3. Tech Stack

| Category | Technology / Service |
|---|---|
| Cloud Provider | Amazon Web Services (AWS) — Free Tier |
| IaC Tool | HashiCorp Terraform |
| Terraform Backend | HCP Terraform (Cloud — Free Tier) |
| CI/CD | GitHub Actions |
| Content Storage | Amazon S3 (Private Bucket) |
| Content Delivery | Amazon CloudFront with OAC |
| Security | AWS IAM (Least Privilege Policy) |
| Local Environment | WSL Ubuntu |
| Version Control | GitHub |

---

## 4. Features

- Infrastructure fully defined and provisioned as code using Terraform — no manual AWS Console resource creation (except IAM user and policy)
- Fully automated CI/CD pipeline via GitHub Actions with both push-triggered and manual workflow dispatch triggers
- Private S3 bucket with all public access blocked — zero direct internet exposure
- CloudFront OAC enforces that only the specific CloudFront distribution can access S3 bucket data
- HTTP to HTTPS automatic redirect enforced at CloudFront distribution level
- Global content delivery with no geo-restrictions
- HCP Terraform remote backend with state locking for safe, consistent infrastructure operations
- IAM least-privilege user with permissions scoped to specific provisioned resource ARNs post-deployment
- Automated S3 sync and CloudFront cache invalidation on every deployment
- S3 bucket versioning enabled for content history and recovery
- S3 lifecycle policy for automated backup version management and storage cost control
- Dedicated `destroy.yml` workflow for safe, manual infrastructure teardown
- `.gitignore` configured to prevent sensitive files (`.tfstate`, `.tfvars`, `.terraform/`) from being committed to the repository
- Reproducible, auditable deployment — every infrastructure change tracked through Git history

---

## 5. Repository Structure

```
Project1-secure-cdn-infra/
├── .github/
│   └── workflows/
│       ├── deploy.yml
│       └── destroy.yml
├── terraform/
│   ├── modules/
│   │   ├── cloudfront/
│   │   │   ├── main.tf
│   │   │   ├── variables.tf
│   │   │   └── outputs.tf
│   │   └── s3/
│   │       ├── main.tf
│   │       ├── variables.tf
│   │       └── outputs.tf
│   ├── dev.tfvars
│   ├── main.tf
│   ├── variables.tf
│   └── outputs.tf
├── website/
│   ├── index.html
│   ├── script.js
│   └── style.css
├── assets/
│   └── architecture.svg
├── .gitignore
└── README.md
```

---

## 6. CI/CD Pipeline

### Pipeline Overview

| Workflow | Trigger | Purpose |
|---|---|---|
| `deploy.yml` | On push to `main` + manual dispatch | Provision infrastructure and deploy application |
| `destroy.yml` | Manual dispatch only | Safely tear down all provisioned infrastructure |

### Workflow: deploy.yml

```
YOUR CODE (local WSL / GitHub repo)
        │
        │ git push
        ▼
GITHUB ACTIONS  ◄────────────────────────────────┐
(Orchestrator)                                    │
        │                                         │
        │ 1. Sets up environment                  │ Reports
        │ 2. Injects secrets                      │ success/fail
        │ 3. Runs terraform commands              │
        │                                         │
        ▼                                         │
HCP TERRAFORM                                     │
(Infrastructure Brain)                            │
        │                                         │
        │ 4. Reads current state file             │
        │ 5. Compares with new code               │
        │ 6. Plans the diff                       │
        │ 7. Applies changes to AWS               │
        │ 8. Updates state file                   │
        │                                         │
        ▼                                         │
AWS CLOUD                                         │
(Actual Infrastructure)                           │
        │                                         │
        │ 9. Resources created/updated            │
        │                                         │
        ▼                                         │
GITHUB ACTIONS (resumes)  ───────────────────────┘
        │
        │ 10. aws s3 sync → uploads files
        │ 11. CloudFront invalidation
        ▼
DEPLOYMENT COMPLETE
```

### Workflow: destroy.yml

```
Trigger: Manual workflow_dispatch ONLY (intentional safety gate)
        │
        ▼
Step 1: Checkout repository
        │
        ▼
Step 2: Configure AWS credentials (from GitHub Secrets)
        │
        ▼
Step 3: Setup Terraform (with HCP Terraform token)
        │
        ▼
Step 4: terraform init (connects to HCP Terraform backend)
        │
        ▼
Step 5: terraform destroy -auto-approve (tear down AWS infra)
        │
        ▼
All AWS resources destroyed
```

---

## 7. Security Design

### IAM Least Privilege

- A dedicated IAM user was created exclusively for this project — no shared credentials.
- A custom IAM policy was created in AWS Console with the minimum required permissions.
- Post-deployment, the IAM policy was updated to scope all resource-level permissions to the specific S3 bucket ARN and specific CloudFront distribution ARN — eliminating wildcard resource access.
- Access key ID and secret are stored exclusively as GitHub Actions Secrets, HCP Terraform workspace environment variables, and AWS CLI named profile locally — never committed to the repository.

### S3 Bucket Security

- All public access blocked via `aws_s3_bucket_public_access_block` — four block settings all set to `true`.
- No S3 bucket ACLs granting public read.
- Bucket policy explicitly denies all principals except the specific CloudFront OAC service principal.

### CloudFront OAC

- CloudFront Origin Access Control (OAC) signs every request from CloudFront to S3 using AWS Signature Version 4 (SigV4).
- S3 validates that requests originate from the authorized CloudFront distribution only.

---

## 8. Verified Tests

The following tests were conducted and verified post-deployment in local WSL (Ubuntu) terminal:

### Test 1 — S3 Bucket Direct Public Access Blocked

```bash
curl -I https://<your-bucket-name>.s3.<your-region>.amazonaws.com
```

**Result:** `HTTP/1.1 403 Forbidden` ✅

### Test 2 — Scoped Deployment Worker Boundary Test (IAM Identity)

```bash
AWS_PROFILE=<your-profile-name> aws s3api get-object \
  --bucket <your-bucket-name> \
  --key index.html local_audit_test.html
```

**Result:** `An error occurred (AccessDenied) when calling the GetObject operation` ✅

### Test 3 — Valid Gateway Authentication Test (The Authorized Path)

```bash
curl -I https://<your-cloudfront-id>.cloudfront.net/index.html
```

**Result:** `HTTP/2 200` ✅

### Test 4 — HTTP to HTTPS Redirect

```
http://<your-cloudfront-id>.cloudfront.net/index.html
```
*(entered in browser)*

**Result:** Redirected to secure HTTPS automatically ✅

---

## 9. Future Improvements

- **OIDC federation — short-lived role tokens** — Eliminate long-lived access keys entirely by configuring OpenID Connect (OIDC) between GitHub Actions and AWS. GitHub Actions would assume an IAM Role dynamically per pipeline run using short-lived, auto-expiring tokens.

- **Manage IAM fully via Terraform** — Bring the IAM user, custom policy, and access key creation fully under Terraform management to achieve true end-to-end Infrastructure as Code and make the IAM layer reproducible and version-controlled.

---

*THE END*