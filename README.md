# Employee Management System: Automated Blue/Green Deployment on AWS EKS

A full-stack **Employee Management System** (React + Spring Boot + MySQL) delivered through an end-to-end DevOps platform on AWS. Terraform provisions the infrastructure, Jenkins runs the quality gates and builds, and Helm performs **zero-downtime blue/green releases** to a **private Amazon EKS cluster**. Database credentials are delivered through **IRSA and AWS Secrets Manager**, and the application is served over HTTPS on a custom domain through **ALB + ACM + Route 53**.

> The focus of this repository is the **infrastructure, delivery pipeline and release strategy**, not the application's business logic.

---

## Table of contents

1. [Highlights](#highlights)
2. [Architecture](#architecture)
3. [Tech stack](#tech-stack)
4. [Repository structure](#repository-structure)
5. [Infrastructure details](#infrastructure-details)
6. [CI/CD pipeline](#cicd-pipeline)
7. [Blue/green deployment](#bluegreen-deployment)
8. [Security design](#security-design)
9. [Getting started](#getting-started)
10. [Design decisions](#design-decisions)
11. [Planned improvements](#planned-improvements)
12. [Author](#author)

---

## Highlights

- **Infrastructure as Code**: modular Terraform (`vpc`, `eks`, `rds`, `ecr`, `ec2`) with per-environment stacks, an **S3 remote backend with state locking**, and cross-stack outputs through remote state.
- **Network isolation**: separate private subnets for EKS nodes, load balancers and RDS, a **private-only EKS API endpoint**, and access to the cluster through a bastion host using **EKS Access Entries**.
- **CI/CD with Jenkins**: separate pipelines for frontend and backend with build, tests, **SonarQube quality gate**, Docker image build, push to **ECR** and Helm deployment.
- **Blue/green releases**: the pipeline detects the live color, deploys the other, waits for health with `--wait --atomic` (automatic rollback on failure), and switches traffic after a **manual approval**. On the first run it deploys blue by default.
- **Secrets without static credentials**: the backend reads RDS credentials from **AWS Secrets Manager** at startup through **IRSA (OIDC federation)**, using a least-privilege IAM role bound to one Kubernetes service account.
- **Secure edge**: **ALB Ingress** with an **ACM** certificate, HTTP-to-HTTPS redirect, a TLS 1.3 policy, and DNS in **Route 53**.

---

## Architecture

### Infrastructure diagram

```mermaid
flowchart TB
    user(["User / Browser"])
    dev(["Developer"])
    dns["Route 53<br/>app.your-domain"]

    user -->|"HTTPS 443"| dns

    subgraph aws["AWS Cloud - ap-south-1"]
        acm["ACM certificate"]
        ecr["Amazon ECR<br/>frontend and backend repositories"]
        sm["AWS Secrets Manager<br/>RDS master credentials"]
        s3["S3 bucket<br/>Terraform state and lock"]

        subgraph vpc["VPC - 2 Availability Zones"]
            igw["Internet Gateway"]

            subgraph pub["Public subnets"]
                alb["Application Load Balancer<br/>80 redirects to 443"]
                bastion["Bastion host<br/>kubectl and helm"]
                jenkins["Jenkins and SonarQube<br/>EC2 instance"]
                nat["NAT Gateway"]
            end

            subgraph priv["Private subnets"]
                subgraph eks["Amazon EKS - private API endpoint"]
                    lbc["AWS Load Balancer Controller<br/>IRSA"]
                    fe["Frontend pods<br/>nginx - React build"]
                    be["Backend pods<br/>Spring Boot - IRSA"]
                end
            end

            subgraph dbsub["Database private subnets"]
                rds[("RDS MySQL")]
            end
        end
    end

    dns --> alb
    alb -.->|"certificate"| acm
    alb -->|"/"| fe
    alb -->|"/api and auth paths"| be
    be -->|"3306"| rds
    be -.->|"IRSA: read secret"| sm
    rds -.->|"managed master password"| sm
    eks -->|"egress via NAT"| nat
    nat --> igw
    dev -->|"git push"| jenkins
    jenkins -->|"push images"| ecr
    jenkins -->|"helm upgrade via bastion/EKS access"| eks
    eks -.->|"pull images"| ecr
    bastion -->|"kubectl"| eks
```

### Request flow

1. The user opens `https://app.your-domain`. **Route 53** resolves the name to the **ALB**.
2. The ALB terminates TLS with the **ACM** certificate and redirects HTTP to HTTPS.
3. Ingress rules route `/` to the **frontend** (nginx serving the React build) and `/api`, `/authenticate`, `/login`, `/register`, `/reset-password` and `/verify-username` to the **backend**.
4. On startup the backend assumes its **IRSA role**, reads the database credentials from **Secrets Manager**, and connects to **RDS MySQL** in the isolated database subnets.

---

## Tech stack

| Area | Tools |
|---|---|
| Cloud | AWS: VPC, EKS, EC2, RDS, ECR, ALB, ACM, Route 53, IAM, Secrets Manager, S3 |
| IaC | Terraform (modular, remote state with locking) |
| CI/CD | Jenkins (declarative pipelines), SonarQube |
| Containers | Docker, `nginx:alpine`, `eclipse-temurin:11-jre` |
| Orchestration | Kubernetes (EKS 1.36), Helm |
| Application | React (frontend), Spring Boot 2.7 / Java 11 (backend), MySQL 8.4 |

---

## Repository structure

```text
.
├── backend/                     # Spring Boot application, Dockerfile, SQL scripts
│   ├── sql/                     # Database and table creation scripts
│   └── src/                     # Application code and tests
├── frontend/                    # React application, Dockerfile
├── helm_charts/
│   ├── namespace/               # Namespace chart
│   ├── backend/                 # Backend Deployment + ConfigMap (values-blue / values-green)
│   ├── frontend/                # Frontend Deployment (values-blue / values-green)
│   ├── backend-service/         # Backend Service (selector switches blue <-> green)
│   ├── frontend-service/        # Frontend Service (selector switches blue <-> green)
│   ├── app-ingress/             # ALB Ingress (host, TLS, routing)
│   ├── backend-serviceaccount/  # Service account for the backend (IRSA)
│   ├── loadbalancer_serviceaccount/  # Service account for the AWS Load Balancer Controller (IRSA)
│   └── helm_commands.txt        # Helm commands used for setup
├── infrastructure/terraform/
│   ├── modules/                 # vpc, eks, rds, ecr, ec2
│   └── environments/
│       ├── dev-infra/           # VPC, EKS, RDS, ECR, bastion
│       └── jenkins-infra/       # Jenkins server and its IAM access
├── jenkins/
│   ├── backend/Jenkinsfile      # Backend pipeline
│   ├── frontend/Jenkinsfile     # Frontend pipeline
│   └── jenkins-tools.sh         # Jenkins tool setup
└── kubernetes/                  # Plain manifests (reference)
```

---

## Infrastructure details

### Network (region `ap-south-1`, two Availability Zones)

| Layer | Subnets | Purpose |
|---|---|---|
| Public | `10.0.1.0/24` | Bastion host, NAT gateway |
| Private (cluster) | `10.0.3.0/24`, `10.0.4.0/24` | EKS worker nodes |
| Load balancer (public) | `10.0.5.0/27`, `10.0.5.32/27` | Internet-facing ALB |
| Load balancer (private) | `10.0.5.64/27`, `10.0.5.96/27` | Internal load balancers |
| Database (private) | `10.0.6.0/28`, `10.0.6.128/28` | RDS subnet group |

### Compute and data

| Component | Configuration |
|---|---|
| EKS cluster | Version 1.36, **private API endpoint only**, `API` authentication mode (Access Entries) |
| Node group | `t3.medium`, min 1 / desired 1 / max 2, in private subnets |
| Bastion | `t3.large`, used to reach the private cluster endpoint |
| RDS | MySQL 8.4, `db.t3.micro`, 20 GB, private subnets, **master password managed by AWS Secrets Manager**, port 3306 allowed only from the EKS node security group |
| ECR | `frontend` and `backend` repositories with scan-on-push |

### Terraform layout

- **Modules** hold reusable building blocks (`vpc`, `eks`, `rds`, `ecr`, `ec2`).
- **Environments** compose the modules with environment-specific `tfvars`.
- **Remote state** is stored in S3 with state locking. The `jenkins-infra` stack reads outputs of the main stack through `terraform_remote_state`.

---

## CI/CD pipeline

Two independent Jenkins pipelines (frontend and backend) follow the same pattern.

```mermaid
flowchart LR
    A["Checkout"] --> B["Build and test<br/>Maven / npm"]
    B --> C["SonarQube analysis"]
    C --> D{"Quality gate<br/>passed?"}
    D -->|"No"| X["Fail pipeline"]
    D -->|"Yes"| E["Docker build<br/>tag: buildNumber_commitSHA"]
    E --> F["Push to ECR"]
    F --> G["Detect live color<br/>blue or green"]
    G --> H["Helm deploy to idle color<br/>--wait --atomic"]
    H --> I{"Manual approval"}
    I -->|"Approve"| J["Switch Service selector<br/>to new color"]
    I -->|"Reject"| K["Keep current version live"]
```

| Stage | What it does |
|---|---|
| Checkout / environment checks | Pulls the code and validates required variables |
| Build and test | Maven (backend) or npm (frontend) |
| SonarQube analysis + quality gate | Static analysis; the pipeline stops if the gate fails |
| Docker build | Packages the application; image tagged `buildNumber_commitSHA` |
| Push to ECR | Authenticates to AWS and pushes the image |
| Identify current version | Reads which color (blue/green) the Service currently targets |
| Deployment | `helm upgrade --install` of the idle color with `--wait --atomic` |
| Manual approval | A human approves before traffic is switched |

---

## Blue/green deployment

Each application has **two Deployments** (blue and green) and **one Service** whose selector decides which color receives traffic.

```mermaid
flowchart LR
    ing["ALB Ingress"] --> svc["Service<br/>selector: version = blue"]
    svc ==>|"live traffic"| blue["Deployment BLUE<br/>current release"]
    svc -.->|"after approval"| green["Deployment GREEN<br/>new release"]
```

1. The pipeline reads the Service selector to find the **live color**.
2. It deploys the new image to the **idle color** with `--wait --atomic`. If the pods do not become ready, Helm **rolls back automatically** and live traffic is never affected.
3. After **manual approval**, the Service selector is switched to the new color, so users move to the new release with no downtime.
4. The previous color stays deployed, so reverting is a selector switch.
5. On a fresh cluster with no live color, the pipeline **defaults to blue**.

---

## Security design

| Area | Implementation |
|---|---|
| Cluster access | Private API endpoint, reached only through the bastion; access granted with **EKS Access Entries** |
| Pod-to-AWS access | **IRSA**: trust policy scoped to a specific namespace and service account, with no static AWS keys in pods |
| Database credentials | RDS-managed master password in **Secrets Manager**; the backend fetches it at startup (with a plain-environment fallback for local development) |
| Database network | Private subnets, no public access, port 3306 only from the node security group |
| Transport security | ACM certificate, HTTP-to-HTTPS redirect, `ELBSecurityPolicy-TLS13-1-2-2021-06` |
| Supply chain | SonarQube quality gate, ECR scan-on-push, images tagged by commit SHA |

---

## Getting started

### Prerequisites

- AWS account and CLI configured, region `ap-south-1`
- Terraform, `kubectl`, Helm, Docker
- A domain in Route 53 and an ACM certificate in the same region
- An S3 bucket for Terraform state (its name goes into each `backend.hcl` file, see step 1)

### 1. Provision the infrastructure

> **Before you run Terraform:** replace the S3 bucket name with your own bucket in every `backend.hcl` file (for example `infrastructure/terraform/environments/dev-infra/backend.hcl` and `infrastructure/terraform/environments/jenkins-infra/backend.hcl`). S3 bucket names are globally unique, so the default bucket name will not work for you.

```bash
cd infrastructure/terraform/environments/dev-infra
terraform init -backend-config=backend.hcl
terraform plan -var-file=terraform.tfvars -out=dev_infra.plan
terraform apply dev_infra.plan
```

Then provision the Jenkins server:

```bash
cd ../jenkins-infra
terraform init -backend-config=backend.hcl
terraform apply
```

### 2. Connect to the cluster

Log in to the bastion host, then:

```bash
aws eks update-kubeconfig --name <cluster-name> --region ap-south-1
kubectl get nodes
```

### 3. Install the cluster add-ons and base charts

Install the AWS Load Balancer Controller (service account chart first), then create the namespace and service accounts. The exact commands used are in [`helm_charts/helm_commands.txt`](helm_charts/helm_commands.txt).

```bash
helm install namespace ./helm_charts/namespace -f ./helm_charts/namespace/values-dev.yaml
helm install backend-sa ./helm_charts/backend-serviceaccount
```

### 4. Configure Jenkins

1. Install the required plugins and tools using `jenkins/jenkins-tools.sh`.
2. Connect Jenkins to SonarQube (server URL and token).
3. Add credentials for AWS/ECR access.
4. Create two pipeline jobs pointing at `jenkins/backend/Jenkinsfile` and `jenkins/frontend/Jenkinsfile`.

### 5. Deploy

Run the backend and frontend pipelines. On the first run the application is deployed to **blue**. Approve the traffic switch when prompted, then deploy the ingress:

```bash
helm upgrade --install app-ingress ./helm_charts/app-ingress \
  --set ingress.certificateArn=<ACM_CERTIFICATE_ARN> \
  -n dev-emp
```

Create a Route 53 **alias record** from your domain to the ALB, then open `https://<your-domain>`.

### Local development

The backend reads its database settings from environment variables, so it runs locally without AWS. See [`backend/example_config.properties`](backend/example_config.properties) and the SQL scripts in [`backend/sql`](backend/sql).

---

## Design decisions

| Decision | Reason |
|---|---|
| **Private EKS endpoint + bastion** | Removes the Kubernetes API from the public internet |
| **IRSA instead of node IAM roles or keys** | Permissions are granted per service account, not to every pod on a node |
| **RDS-managed secret** | No database password in Terraform variables, code or images |
| **Blue/green with Helm and Service selector** | Instant switch and instant revert, with no downtime |
| **Separate charts for workloads and Services** | The Service (traffic) can change independently of the Deployment (release) |
| **Terraform modules + per-environment stacks** | Reuse across environments with different `tfvars` |
| **Remote state with locking** | Safe collaboration and no state corruption from concurrent runs |

---

## Planned improvements

- Move `JWT_SECRET` into Secrets Manager
- Add Trivy image and IaC scanning, and `helm lint` to the pipelines
- Add HPA, PodDisruptionBudgets and NetworkPolicies, and run more than one replica
- Add Prometheus and Grafana for monitoring and alerting
- Manage Route 53 records and the ACM certificate in Terraform
- GitOps delivery with Argo CD
- Add `qa` and `prod` environments using the existing modules

---

## Author

**Sujeeth Bendapudi**: DevOps / Cloud Engineer
GitHub: [sujeeth29](https://github.com/sujeeth29)
