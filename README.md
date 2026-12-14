# 🔒 AWS Serverless Security Scanner & Automated DevSecOps Pipeline

A production-grade, **scale-to-zero ($0.00/month idle)** serverless web application deployed on AWS using modular **Terraform** and a self-verifying **GitHub Actions DevSecOps CI/CD pipeline**.

## 🌐 Live Verification Endpoints
* **Live CloudFront Web Dashboard:** [https://d1fcv4jdl2evur.cloudfront.net](https://d1fcv4jdl2evur.cloudfront.net)
* **Live HTTP API Gateway Endpoint:** `https://j92trfl5hg.execute-api.us-east-1.amazonaws.com`
* **Health Check Route:** `GET https://j92trfl5hg.execute-api.us-east-1.amazonaws.com/health`
* **Security Scan Route:** `POST https://j92trfl5hg.execute-api.us-east-1.amazonaws.com/scan`
* **Source Repository & CI/CD Runs:** [https://github.com/iqqygov-sys/AWS_Sec_Scanner](https://github.com/iqqygov-sys/AWS_Sec_Scanner)

---

## 🏗️ High-Level Design (HLD) & Architecture

```text
                        ┌──────────────────────────────────────────┐
                        │           GitHub Repository              │
                        │   (Terraform IaC + Python + Frontend)    │
                        └────────────────────┬─────────────────────┘
                                             │ Push / PR
                                             ▼
┌────────────────────────────────────────────────────────────────────────────────────┐
│                       GitHub Actions DevSecOps CI/CD Pipeline                      │
│  ┌──────────────────────┐    ┌──────────────────────┐    ┌──────────────────────┐  │
│  │  1. Validate & Scan  │───▶│  2. Automated Deploy │───▶│  3. E2E Smoke Tests  │  │
│  │  • terraform fmt/val │    │  • AWS OIDC Auth     │    │  • GET /health (200) │  │
│  │  • TFLint (AWS rules)│    │  • S3/DynamoDB Lock  │    │  • POST /scan (200)  │  │
│  │  • Checkov Policy    │    │  • terraform apply   │    │  • JSON Payload Check│  │
│  └──────────────────────┘    └──────────┬───────────┘    └──────────────────────┘  │
└─────────────────────────────────────────┼──────────────────────────────────────────┘
                                          │ Provision & Update
                                          ▼
┌────────────────────────────────────────────────────────────────────────────────────┐
│                              AWS Cloud (us-east-1)                                 │
│                                                                                    │
│   ┌──────────────┐       HTTPS       ┌─────────────────────┐      OAC (Private)    │
│   │   End User   │──────────────────▶│  Amazon CloudFront  │────────────────────┐  │
│   └──────┬───────┘                   │  (Edge CDN + TLS)   │                    │  │
│          │                           └─────────────────────┘                    ▼  │
│          │                                                           ┌──────────────────┐
│          │   POST /scan & GET /health (HTTPS + CORS)                 │    Amazon S3     │
│          ▼                                                           │ (Static Frontend)│
│   ┌─────────────────────┐      IAM Invoke      ┌──────────────────┐  └──────────────────┘
│   │  API Gateway (v2)   │─────────────────────▶│    AWS Lambda    │
│   │     (HTTP API)      │                      │  (Python 3.12)   │
│   └─────────────────────┘                      └────────┬─────────┘
│                                                         │ PutItem (Least-Privilege IAM)
│                                                         ▼
│                                                ┌──────────────────┐
│                                                │ Amazon DynamoDB  │
│                                                │ (PAY_PER_REQUEST)│
│                                                └──────────────────┘
└────────────────────────────────────────────────────────────────────────────────────┘
Core Architectural Decisions
    1. Zero-Trust Frontend Delivery: The S3 bucket (sec-scanner-frontend-prod-*) blocks all public access (BlockPublicAcls, IgnorePublicAcls, BlockPublicPolicy, RestrictPublicBuckets) and serves static assets exclusively over HTTPS through Amazon CloudFront using Origin Access Control (OAC).
    2. Scale-to-Zero Serverless Compute & Storage: Uses API Gateway HTTP API (v2), AWS Lambda (Python 3.12), and DynamoDB (PAY_PER_REQUEST) so compute and database costs drop to $0.00/month when idle while automatically scaling on demand.
    3. Keyless CI/CD Authentication (OIDC): Eliminates static AWS_ACCESS_KEY_ID secrets in GitHub. GitHub Actions exchanges short-lived OIDC tokens for an AWS IAM deployment role (GitHubActions-Devops-Deployer).
    4. Shift-Left Infrastructure Security: Every pull request and push runs terraform fmt, terraform validate, TFLint (with the AWS ruleset), and Checkov static policy scanning before any infrastructure changes are applied.
    5. Architectural Policy Governance (.checkov.yaml): Consciously documents FinOps/architectural trade-offs (skipping KMS CMKs, VPC Lambda attachment, and WAF to maintain a $0.00/month serverless footprint) rather than blindly disabling security scanners.
    6. Automated Post-Deploy E2E Verification: After terraform apply, the pipeline extracts live Terraform outputs and executes automated curl + jq integration checks against /health and /scan to verify application availability end-to-end.
📁 Repository Structure
Plaintext
├── .github/workflows/
│   └── terraform-pipeline.yml   # CI/CD: Lint, Checkov, OIDC Deploy, E2E HTTP Tests
├── .checkov.yaml                # Documented security & FinOps policy exceptions
├── .tflint.hcl                  # TFLint configuration with AWS provider plugin
├── src/
│   ├── backend/
│   │   └── main.py              # Python 3.12 Lambda handler (/health, /scan, CORS)
│   └── frontend/
│       └── index.html           # Interactive dark-mode Security Scanner dashboard
└── terraform/
    ├── main.tf                  # Terraform S3 remote state & DynamoDB lock backend
    ├── variables.tf             # Environment & project variables
    ├── frontend.tf              # Private S3 bucket, CloudFront CDN, OAC, S3 object sync
    ├── api_gateway.tf           # HTTP API Gateway v2, CORS, routes, Lambda permissions
    ├── lambda.tf                # Archive packaging, IAM execution role, CloudWatch logs
    ├── dynamodb.tf              # On-demand DynamoDB table for scan persistence
    └── outputs.tf               # Live CloudFront, API Gateway, and DynamoDB outputs
📘 Operational Playbook & Deployment Runbook
1. One-Time Bootstrap Setup
    1. Remote State Backend (us-east-1):
       Bash
       aws s3api create-bucket --bucket sec-scanner-tfstate-<ACCOUNT_ID> --region us-east-1
       aws s3api put-bucket-versioning --bucket sec-scanner-tfstate-<ACCOUNT_ID> --versioning-configuration Status=Enabled
       
       aws dynamodb create-table \
         --table-name sec-scanner-tflocks \
         --attribute-definitions AttributeName=LockID,AttributeType=S \
         --key-schema AttributeName=LockID,KeyType=HASH \
         --billing-mode PAY_PER_REQUEST \
         --region us-east-1
    2. GitHub OIDC Federation:
        ◦ Configure IAM OIDC Identity Provider https://token.actions.githubusercontent.com (audience sts.amazonaws.com).
        ◦ Create IAM Role GitHubActions-Devops-Deployer scoped to repo:iqqygov-sys/AWS_Sec_Scanner:* and save its ARN as repository secret AWS_ROLE_TO_ASSUME.
2. Verification & Health Check Commands
Bash
# 1. Verify API Gateway /health endpoint
curl -i [https://j92trfl5hg.execute-api.us-east-1.amazonaws.com/health](https://j92trfl5hg.execute-api.us-east-1.amazonaws.com/health)

# 2. Submit a test domain scan
curl -X POST [https://j92trfl5hg.execute-api.us-east-1.amazonaws.com/scan](https://j92trfl5hg.execute-api.us-east-1.amazonaws.com/scan) \
  -H "Content-Type: application/json" \
  -d '{"domain": "example.com"}'

# 3. Verify scan persistence in DynamoDB
aws dynamodb scan --table-name sec-scanner-scan-rsults-prod --max-items 5

# 4. Invalidate CloudFront edge cache after manual frontend updates
aws cloudfront create-invalidation --distribution-id E207Q3LVUZOQU3 --paths "/*"
3. Incident Troubleshooting Matrix
Symptom	Root Cause	Resolution
API Gateway returns 500 with empty Lambda logs	API Gateway v2 integration misconfiguration (payload_format_version or invoke_arn).	Ensure payload_format_version = "2.0" and integration_uri = aws_lambda_function.scanner_api.invoke_arn in terraform/api_gateway.tf.
API Gateway returns 500 with Python traceback	Syntax/indentation error or runtime exception in src/backend/main.py.	Validate with python3 -m py_compile src/backend/main.py and check /aws/lambda/sec-scanner-handler-prod in CloudWatch Logs.
CloudFront serves stale frontend HTML	Edge nodes caching previous index.html.	Run aws cloudfront create-invalidation --distribution-id E207Q3LVUZOQU3 --paths "/*".
TFLint fails with GitHub API 403 rate limit	Unauthenticated plugin download on shared runner IP.	Pass GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }} to tflint --init.
4. Clean Teardown Procedure
Bash
cd terraform
terraform init
terraform destroy -auto-approve
