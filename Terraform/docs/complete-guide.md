# Buildin10 Terraform Platform

Buildin10 Terraform Platform is a small, complete reference project for learning how to put an enterprise delivery platform around Terraform. It demonstrates shared modules, team-owned environments, pull-request plans, policy checks, approvals, Terraform state, and controlled apply operations through Atlantis.

**Watch the complete walkthrough:** [Buildin10 Terraform Platform on YouTube](https://youtu.be/IwlKsIsUGNI)

**Watch the full series:** [Buildin10 Platform Engineering playlist](https://www.youtube.com/playlist?list=PLByK8VFfz1YA)

The repository is intentionally provider-neutral. The tracked Terraform configuration uses the built-in `terraform_data` resource to create a stateful service record. It creates no paid cloud resources and needs no cloud credentials. Organizations can later replace or extend the example module with their own infrastructure-provider modules without putting account details in this repository.

## Table of contents

- [A. Project introduction](#a-project-introduction)
- [B. Architecture](#b-architecture)
- [C. Repository structure](#c-repository-structure)
- [D. Prerequisites](#d-prerequisites)
- [E. Complete installation from scratch](#e-complete-installation-from-scratch)
- [F. Understanding the teams](#f-understanding-the-teams)
- [G. Run the complete demonstration](#g-run-the-complete-demonstration)
- [H. Important Terraform concepts](#h-important-terraform-concepts)
- [I. Troubleshooting](#i-troubleshooting)
- [J. Cleanup](#j-cleanup)
- [K. Learning roadmap](#k-learning-roadmap)
- [Security and history](#security-and-history)
- [Validation scope](#validation-scope)

## A. Project introduction

### Why a Terraform platform is useful

Terraform is the infrastructure engine: it reads configuration, compares desired state with recorded state, creates a plan, and applies approved changes.

An enterprise Terraform platform is everything around that engine:

- a shared repository and review process;
- reusable modules;
- protected state storage and locking;
- automated plan execution;
- policy and format checks;
- team ownership and approval;
- consistent Terraform and Atlantis versions; and
- an audit trail connected to pull requests.

Running Terraform from individual laptops does not scale. Laptops have different credentials, provider versions, environment variables, and local state. Two engineers can also plan or apply at the same time, and an approved pull request is not necessarily the configuration that ran.

Atlantis moves plan and apply into one controlled workflow. It reads the same repository that GitHub reviewers see, posts plans to pull requests, records approval requirements, locks project operations, and applies the reviewed configuration through a single service.

### What this repository demonstrates

```text
GitHub Pull Request
        |
        v
  Atlantis Plan
        |
        v
  Policy Checks
        |
        v
 Team Approval
        |
        v
  Terraform Apply
```

The learning workload records this metadata in Terraform state:

```hcl
{
  name        = "demo"
  team        = "web-team"
  environment = "staging"
  release     = "demo-v1"
  managed_by  = "terraform"
}
```

It deliberately does not provision a VM, network, or other billable object. That makes the workflow reproducible without an infrastructure account. See [State storage](state-backends.md) before connecting an organization-specific provider or production backend.

## B. Architecture

```mermaid
flowchart LR
    Teams["Engineering teams<br/>platform, web, data"] --> Repos["GitHub repository"]
    Repos --> PR["Pull request"]
    PR -->|webhook and repository data| Atlantis["Atlantis on Ubuntu VM"]
    Atlantis --> Checks["Policy checks<br/>format and validate"]
    Checks --> Plan["Terraform plan"]
    Plan --> Review["CODEOWNERS review<br/>and approval"]
    Review --> Apply["Controlled Terraform apply"]
    Apply --> Terraform["Terraform 1.17.2"]
    Terraform <--> State["State storage<br/>local demo or remote backend"]
    Terraform --> Targets["Infrastructure targets<br/>optional provider integrations"]
```

1. **Engineering teams** change files they own. Platform changes affect the shared module; web and data changes remain under their own directories.
2. **GitHub repositories** hold configuration, ownership rules, Atlantis projects, and review history.
3. **Pull requests** are the proposed-change boundary.
4. **Atlantis** receives the GitHub webhook, checks out the pull request, and runs the configured projects.
5. **Policy checks** run `terraform fmt -check -recursive` and `terraform validate` before plan output is accepted.
6. **Approval** comes from GitHub review. Atlantis also requires the pull request to be approved, mergeable, and not behind its base branch.
7. **Terraform** calculates and applies the reviewed change. The pinned binary is included in the Atlantis container image.
8. **State storage** records the current service metadata. This repository defaults to local state for a complete, credential-free demonstration.
9. **Infrastructure targets** are absent from the public demo. Teams can integrate their approved provider and remote backend after reviewing its security requirements.

More detail is in [Architecture](architecture.md).

### Demo environment diagram

![Terraform and Atlantis demo architecture](../Images/Terraform%20and%20Atlantis%20Demo%20Architecture.png)

This diagram shows the end-to-end pull-request demonstration and its team boundaries. The repository's public learning workload uses `terraform_data`; the compute and firewall boxes illustrate the provider-backed resources an organization can add later. The remote-state box is a production target; the tracked demonstration starts with local state as described in [State storage and locking](state-backends.md).

### Production platform blueprint

![Enterprise infrastructure as code blueprint](../Images/Enterprise%20Infrastructure%20as%20Code%20Blueprint.png)

This second diagram expands the same control-plane idea into a production platform. Its provider, networking, secrets, observability, and policy products are conceptual choices, not requirements configured by this repository. A real adoption must supply its own approved identities, state backend, policies, network controls, backups, and infrastructure targets.

## C. Repository structure

```text
.
|-- .gitignore
|-- CODEOWNERS
|-- README.md
|-- atlantis.yaml
|-- Images/
|   |-- Enterprise Infrastructure as Code Blueprint.png
|   `-- Terraform and Atlantis Demo Architecture.png
|-- atlantis/
|   |-- .env.example
|   |-- Dockerfile
|   |-- compose.yaml
|   `-- repos.yaml
|-- docs/
|   |-- architecture.md
|   |-- state-backends.md
|   `-- examples/
|       `-- remote-backend.s3.tf.example
|-- live/
|   |-- data/prod/
|   `-- web/
|       |-- prod/
|       `-- staging/
`-- modules/
    `-- service/
```

### Important directories and files

- **`modules/service/`** contains the reusable, credential-free service module, its input validation, and outputs.
- **`live/data/prod/`** is the data team's production Atlantis project and Terraform root.
- **`live/web/staging/`** is the web team's staging project.
- **`live/web/prod/`** is the web team's production project.
- **`live/`** contains environment-specific inputs. A project in `live/` calls modules but does not own module implementation.
- **`atlantis.yaml`** declares the three Atlantis projects and determines which project changes trigger plans.
- **`atlantis/Dockerfile`** builds Atlantis 0.50.0 with the pinned Terraform 1.17.2 binary because the current Atlantis image does not bundle Terraform.
- **`atlantis/compose.yaml`** starts Atlantis and persists its data in a Docker named volume.
- **`atlantis/repos.yaml`** defines the plan/apply workflow and approval requirements.
- **`atlantis/.env.example`** is the safe template for GitHub and public URL settings.
- **`CODEOWNERS`** maps changed paths to the three team handles.
- **`docs/`** contains the supporting architecture and state-backend explanations.
- **`Images/`** contains the hand-drawn demo and production platform architecture diagrams.
- **`.gitignore`** excludes state, plans, local variable files, Atlantis secrets, credential files, and generated Terraform directories.

There are no Kubernetes, Vault, or Terraform Cloud components in this repository.

## D. Prerequisites

### Ubuntu VM sizing and access

Use a fresh **Ubuntu 24.04 VM** with:

- 2 vCPU;
- 4 GB RAM;
- 20 GB available disk;
- a non-root user with `sudo`;
- a stable outbound HTTPS connection; and
- a public address that GitHub can reach.

One vCPU and 2 GB RAM can run the example, but 2 vCPU and 4 GB RAM gives Docker and Terraform enough room for normal demo work.

### Accounts and software

You need:

- a GitHub account;
- a fork or organization-owned copy of this repository;
- a GitHub personal access token or supported GitHub App credentials;
- Git;
- Docker Engine;
- the Docker Compose plugin;
- Terraform 1.17.2;
- `curl`, `unzip`, `ca-certificates`, `gnupg`, `openssl`, and UFW;
- inbound TCP 22 for administration, unless your hosting environment provides another access method;
- inbound TCP 4141 for the demonstration webhook; and
- outbound TCP 443 to GitHub, container registries, and the Terraform release endpoint.

For a production deployment, expose Atlantis only through a controlled HTTPS reverse proxy or load balancer. This repository does not assume or create one. Port 4141 is sufficient for the isolated demonstration only.

The token needs permission to read the repository and pull requests, write pull-request/issue comments, and write commit statuses. For a classic token, use the narrowest available `repo` or `public_repo` scope appropriate to the repository. A fine-grained token should be restricted to only the fork and grant the repository, pull-request, issue, and commit-status permissions needed by Atlantis.

## E. Complete installation from scratch

Run the commands in order on the **Ubuntu VM**.

### 1. Prepare the Ubuntu VM

Connect over your chosen secure administration channel. Confirm the operating system:

```bash
. /etc/os-release
printf '%s %s\n' "$NAME" "$VERSION_ID"
```

Expected: Ubuntu 24.04.

### 2. Update the operating system

```bash
sudo apt-get update
sudo apt-get upgrade -y
sudo reboot
```

Reconnect after the reboot. Updating packages reduces the risk of running an old kernel or container dependency.

### 3. Install basic dependencies

```bash
sudo apt-get update
sudo apt-get install -y ca-certificates curl git gnupg openssl ufw unzip
```

Confirm Git:

```bash
git --version
```

### 4. Install Docker Engine and Docker Compose

Add Docker's package signing key and Ubuntu package repository:

```bash
sudo install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
  | sudo gpg --dearmor --yes -o /etc/apt/keyrings/docker.gpg
sudo chmod a+r /etc/apt/keyrings/docker.gpg

echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
  | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

sudo apt-get update
sudo apt-get install -y \
  docker-ce \
  docker-ce-cli \
  containerd.io \
  docker-buildx-plugin \
  docker-compose-plugin
```

Allow the current user to call Docker:

```bash
sudo usermod -aG docker "$USER"
newgrp docker
```

Verify the installation:

```bash
docker run --rm hello-world
docker compose version
```

The first command downloads and runs a small test container; the second confirms the Compose plugin.

### 5. Install Terraform 1.17.2

The repository pins this version so host and container validation use the same language version.

```bash
TERRAFORM_VERSION=1.17.2
TERRAFORM_ARCH="$(dpkg --print-architecture)"

curl -fsSLo /tmp/terraform.zip \
  "https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}/terraform_${TERRAFORM_VERSION}_linux_${TERRAFORM_ARCH}.zip"
unzip -o /tmp/terraform.zip -d /tmp/terraform-install
sudo install -m 0755 /tmp/terraform-install/terraform /usr/local/bin/terraform
rm -f /tmp/terraform.zip
rm -rf /tmp/terraform-install

terraform version
```

The archive is downloaded from the Terraform release service. The last command must report `Terraform v1.17.2`.

### 6. Clone the repository

Replace `REPLACE_WITH_GITHUB_OWNER` with the owner of your fork or organization copy:

```bash
cd "$HOME"
git clone https://github.com/REPLACE_WITH_GITHUB_OWNER/buildin10-terraform.git
cd buildin10-terraform
git config user.name "REPLACE_WITH_YOUR_NAME"
git config user.email "REPLACE_WITH_YOUR_COMMIT_EMAIL"
```

Do not add a personal token to the clone URL or commit it to Git.

### 7. Configure GitHub authentication for Git

One supported method is Git Credential Manager or a GitHub personal access token entered when Git prompts. In the browser, create a restricted token; on the **Ubuntu VM**, configure the remote to use normal HTTPS:

```bash
git remote -v
git remote set-url origin \
  https://github.com/REPLACE_WITH_GITHUB_OWNER/buildin10-terraform.git
```

Use SSH only if you have your own public-key workflow. This repository does not contain or require anyone else's SSH key.

Verify that GitHub accepts read access without embedding a secret:

```bash
git ls-remote origin HEAD
```

If prompted, enter your own username and token. Do not paste that token into this README, a command history file, or a committed file.

### 8. Configure team ownership

Edit [CODEOWNERS](../CODEOWNERS) and replace every `YOUR_GITHUB_ORG` with your GitHub organization or account. If using team handles, the platform, web, and data teams must exist in that organization.

```bash
grep -n 'YOUR_GITHUB_ORG' CODEOWNERS
```

When the repository is on GitHub, enable branch protection for the default branch and require:

- a pull request before merging;
- at least one approval;
- CODEOWNER review;
- the branch to be up to date; and
- any Atlantis or organization checks you require.

Path: `CODEOWNERS`

The complete tracked ownership template is:

```text
# Replace YOUR_GITHUB_ORG with your GitHub organization or user account.
# Team handles must exist before these rules can request reviews.

# Platform module changes require platform team review
/modules/ @YOUR_GITHUB_ORG/platform-team

# Web infrastructure changes require web team review
/live/web/ @YOUR_GITHUB_ORG/web-team

# Data infrastructure changes require data team review
/live/data/ @YOUR_GITHUB_ORG/data-team

# Platform workflow and documentation changes require platform team review
/atlantis.yaml @YOUR_GITHUB_ORG/platform-team
/atlantis/ @YOUR_GITHUB_ORG/platform-team
/docs/ @YOUR_GITHUB_ORG/platform-team
/Images/ @YOUR_GITHUB_ORG/platform-team
```

Atlantis enforces `approved`, `mergeable`, and `undiverged`. CODEOWNERS plus GitHub branch protection is what maps those approvals to the correct team.

### 9. Configure Atlantis

Create the ignored local environment file:

```bash
cp atlantis/.env.example atlantis/.env
openssl rand -hex 32
```

Copy the random output into `ATLANTIS_GH_WEBHOOK_SECRET`; generate it again if it is ever exposed.

Edit the file:

```bash
nano atlantis/.env
```

Path: `atlantis/.env`

Complete safe example:

```dotenv
ATLANTIS_GH_USER=REPLACE_WITH_GITHUB_USERNAME
ATLANTIS_GH_TOKEN=REPLACE_WITH_GITHUB_TOKEN
ATLANTIS_GH_WEBHOOK_SECRET=REPLACE_WITH_RANDOM_WEBHOOK_SECRET
ATLANTIS_REPO_ALLOWLIST=github.com/REPLACE_WITH_GITHUB_OWNER/buildin10-terraform
ATLANTIS_ATLANTIS_URL=http://REPLACE_WITH_PUBLIC_VM_ADDRESS:4141
```

Replace every `REPLACE_WITH_...` value:

- `ATLANTIS_GH_USER`: the GitHub account that owns the token;
- `ATLANTIS_GH_TOKEN`: that account's restricted GitHub token;
- `ATLANTIS_GH_WEBHOOK_SECRET`: the output of the `openssl` command;
- `ATLANTIS_REPO_ALLOWLIST`: the fork or organization owner and exact repository name; and
- `ATLANTIS_ATLANTIS_URL`: the externally reachable VM URL, without a trailing slash.

For production, use an HTTPS URL. This lab uses port 4141 directly so the workflow has no hidden reverse-proxy dependency.

Path: `atlantis/repos.yaml`

The complete tracked server policy is:

```yaml
repos:
  - id: /.*/
    apply_requirements:
      - approved
      - mergeable
      - undiverged
    workflow: policy-check
    allowed_overrides: []

workflows:
  policy-check:
    plan:
      steps:
        - init
        - run:
            command: terraform fmt -check -recursive ../../..
        - run:
            command: terraform validate
        - plan
    apply:
      steps:
        - apply
```

This file is mounted read-only. The workflow rejects formatting or validation failures, then permits `apply` only after the server requirements pass.

Path: `atlantis/Dockerfile`

The complete tracked image build is:

```dockerfile
FROM hashicorp/terraform:1.17.2 AS terraform

FROM ghcr.io/runatlantis/atlantis:v0.50.0

COPY --from=terraform /bin/terraform /usr/local/bin/terraform
```

Atlantis 0.50.0 does not bundle Terraform. The multi-stage build copies the pinned Terraform binary into the runtime image without downloading an unversioned tool at startup.

Path: `atlantis/compose.yaml`

The service builds `atlantis/Dockerfile`, exposes port 4141, mounts `repos.yaml`, and stores Atlantis repositories and locks in the `atlantis-data` named volume. No host paths outside this repository need to be configured.

Complete contents:

```yaml
name: buildin10-atlantis

services:
  atlantis:
    build:
      context: .
      dockerfile: Dockerfile
    image: buildin10/atlantis:local
    env_file:
      - .env
    environment:
      ATLANTIS_DATA_DIR: /atlantis-data
      ATLANTIS_PORT: "4141"
      ATLANTIS_REPO_CONFIG: /atlantis-config/repos.yaml
    command: server
    ports:
      - "4141:4141"
    volumes:
      - ./repos.yaml:/atlantis-config/repos.yaml:ro
      - atlantis-data:/atlantis-data
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "curl", "-fsS", "http://localhost:4141/healthz"]
      interval: 10s
      timeout: 5s
      retries: 6
      start_period: 15s

volumes:
  atlantis-data:
```

Path: `atlantis.yaml`

This repository-side file declares all three projects:

```yaml
version: 3

projects:
  - name: web-staging
    dir: live/web/staging
    autoplan:
      enabled: true
      when_modified:
        - "*.tf"
        - "../../../modules/service/*.tf"

  - name: web-production
    dir: live/web/prod
    autoplan:
      enabled: true
      when_modified:
        - "*.tf"
        - "../../../modules/service/*.tf"

  - name: data-production
    dir: live/data/prod
    autoplan:
      enabled: true
      when_modified:
        - "*.tf"
        - "../../../modules/service/*.tf"
```

### 10. Configure Terraform state storage

The credential-free default is the tracked local backend in every `live/` project:

```hcl
terraform {
  backend "local" {}
}
```

Atlantis persists its checkout and local state in the `atlantis-data` Docker volume. This is adequate for a single-server learning demonstration. It is **not** a shared production backend.

Remote state is optional and requires storage that you create and secure yourself. The safe S3-compatible example is [remote-backend.s3.tf.example](examples/remote-backend.s3.tf.example). It uses:

- a unique bucket you own;
- a unique state object key per Terraform root;
- encryption;
- the backend's S3 lock-file mechanism; and
- credentials supplied through the runtime environment, workload identity, or your approved secret manager.

Path: `docs/examples/remote-backend.s3.tf.example`

Complete safe example:

```hcl
# Optional replacement for an environment's backend.tf.
# Copy the settings into backend.tf only after creating your own state bucket
# and granting least-privilege credentials to the Terraform runner.
terraform {
  backend "s3" {
    bucket       = "REPLACE_WITH_UNIQUE_STATE_BUCKET"
    key          = "REPLACE_WITH_REPOSITORY_AND_ENVIRONMENT_STATE_KEY"
    region       = "REPLACE_WITH_STORAGE_REGION"
    encrypt      = true
    use_lockfile = true
  }
}
```

Do not copy a bucket name, endpoint, access key, or secret from another environment. See [State storage and locking](state-backends.md) for the migration procedure and S3 backend requirements.

### 11. Validate Terraform before starting Atlantis

Run these commands from the repository root:

```bash
terraform fmt -check -recursive

for project in \
  live/web/staging \
  live/web/prod \
  live/data/prod
do
  terraform -chdir="$project" init -backend=false
  terraform -chdir="$project" validate
done
```

`init -backend=false` validates modules and syntax without applying or creating demo state. A successful result ends with `Success! The configuration is valid.` for each project.

### 12. Open required ports

The exact firewall command depends on the Ubuntu VM's network policy. For UFW:

```bash
sudo ufw allow OpenSSH
sudo ufw allow 4141/tcp
sudo ufw enable
sudo ufw status verbose
```

Also open TCP 4141 in the VM network/firewall control plane if one exists. Keep this rule limited to GitHub webhook source ranges when the hosting platform supports them. Do not expose Docker or SSH ports that are not required.

### 13. Build and start Atlantis

```bash
docker compose --env-file atlantis/.env \
  -f atlantis/compose.yaml build

docker compose --env-file atlantis/.env \
  -f atlantis/compose.yaml up -d
```

Inspect startup:

```bash
docker compose --env-file atlantis/.env \
  -f atlantis/compose.yaml ps

docker compose --env-file atlantis/.env \
  -f atlantis/compose.yaml logs --tail=100 atlantis
```

The status should become healthy. `CTRL-C` is not needed after `logs --tail`; it prints the selected lines and exits.

### 14. Verify Atlantis

On the Ubuntu VM:

```bash
curl -fsS http://127.0.0.1:4141/healthz
```

Then confirm the public endpoint from another network:

```bash
curl -fsS http://REPLACE_WITH_PUBLIC_VM_ADDRESS:4141/healthz
```

Both checks must succeed before GitHub can deliver webhooks.

### 15. Configure the GitHub webhook

In the GitHub repository:

1. Open **Settings > Webhooks > Add webhook**.
2. Set **Payload URL** to `http://REPLACE_WITH_PUBLIC_VM_ADDRESS:4141/events`.
3. Select **Content type** `application/json`.
4. Use the exact `ATLANTIS_GH_WEBHOOK_SECRET` value from `atlantis/.env`.
5. Select these events: **Pull requests**, **Pull request reviews**, **Issue comments**, and **Pushes**.
6. Save the webhook.

For a production URL, replace the HTTP URL with your controlled HTTPS endpoint.

Open a test pull request or use GitHub's **Redeliver** action on the webhook. Verify a `2xx` response. A successful webhook proves public network delivery; a successful pull-request plan additionally proves repository token and policy configuration.

### 16. Verify GitHub connectivity

Open a pull request later in the walkthrough, or add a comment:

```text
atlantis plan
```

Atlantis must reply with plan output. If it does not, inspect GitHub's webhook **Recent Deliveries** and the container logs:

```bash
docker compose --env-file atlantis/.env \
  -f atlantis/compose.yaml logs --tail=200 atlantis
```

The service cannot be fully verified from this repository alone because GitHub delivery, your token, and the public VM network are user-owned.

## F. Understanding the teams

### Platform team

The **`platform-team`** owns:

- `modules/`;
- `atlantis.yaml`;
- `atlantis/`; and
- `docs/`.

A module change can affect all service projects. [atlantis.yaml](../atlantis.yaml) therefore includes `../../../modules/service/*.tf` in each project's `when_modified` rules, so a module pull request plans web staging, web production, and data production.

### Web team

The **`web-team`** owns `live/web/`. It has independent staging and production Terraform roots:

- `live/web/staging`;
- `live/web/prod`.

Changes in a web environment plan only the matching Atlantis project unless the shared module also changed.

### Data team

The **`data-team`** owns `live/data/`, currently represented by:

- `live/data/prod`.

Its environment has an independent project directory and local state path.

### CODEOWNERS and approval

[CODEOWNERS](../CODEOWNERS) asks the relevant team for review when matching paths change. GitHub branch protection must require CODEOWNER review for that request to become an enforced approval.

Atlantis projects express execution ownership by directory. `atlantis/repos.yaml` requires:

- an approval;
- a mergeable pull request; and
- an undiverged branch.

Atlantis locks its plan/apply operations per project. Teams can change their own directories in separate pull requests, while a platform-module change goes through all affected projects.

## G. Run the complete demonstration

Fork or create this repository on GitHub before the walkthrough. If the fork has a different name, update the allowlist and webhook steps accordingly.

Keep one value stable between plan and apply: do not push additional commits after planning unless you rerun and review the new plan.

### Demo 1: Platform team module change

Create a branch:

```bash
git switch -c demo/platform-metadata
```

Change `managed_by = "terraform"` to `managed_by = "terraform-platform"` in [modules/service/main.tf](../modules/service/main.tf).

Format, validate, and commit:

```bash
terraform fmt -recursive

for project in \
  live/web/staging \
  live/web/prod \
  live/data/prod
do
  terraform -chdir="$project" validate
done

git add modules/service/main.tf
git commit -m "Demo platform metadata change"
git push -u origin demo/platform-metadata
```

Open a pull request to the default branch.

Expected sequence:

1. Atlantis detects the shared module change.
2. Atlantis starts `web-staging`, `web-production`, and `data-production`.
3. The workflow checks formatting and validates each project.
4. Each plan shows the `terraform_data` input changing.
5. GitHub requests platform-team review through CODEOWNERS.
6. The reviewer approves the pull request.
7. An authorized reviewer comments `atlantis apply`.
8. Atlantis applies each unlocked project.

If your GitHub plan is to apply a single project, use:

```text
atlantis apply -p web-staging
```

Then repeat for the other project names shown in the plan. Do not approve or apply a plan you have not inspected.

### Demo 2: Web team change

Create a fresh branch:

```bash
git switch main
git pull --ff-only
git switch -c demo/web-release
```

In [live/web/staging/main.tf](../live/web/staging/main.tf), change:

```hcl
release = "demo-v1"
```

to:

```hcl
release = "demo-v2"
```

Validate, commit, and push:

```bash
terraform fmt -check live/web/staging
terraform -chdir=live/web/staging init -backend=false
terraform -chdir=live/web/staging validate

git add live/web/staging/main.tf
git commit -m "Demo web staging release"
git push -u origin demo/web-release
```

Open a pull request. Only `web-staging` should plan because the changed path is owned by the web project.

Review the displayed release metadata, approve as the web team, and run:

```text
atlantis apply -p web-staging
```

### Demo 3: Data team change

```bash
git switch main
git pull --ff-only
git switch -c demo/data-release
```

In [live/data/prod/main.tf](../live/data/prod/main.tf), change the `release` value from `demo-v1` to `demo-v2`.

Then run:

```bash
terraform fmt -check live/data/prod
terraform -chdir=live/data/prod init -backend=false
terraform -chdir=live/data/prod validate

git add live/data/prod/main.tf
git commit -m "Demo data production release"
git push -u origin demo/data-release
```

Open a pull request. Only `data-production` should plan. CODEOWNERS requests data-team review, and the same approval policy gates `apply`:

```text
atlantis apply -p data-production
```

These three demos show the isolation boundaries:

- team-owned paths select different project plans;
- CODEOWNERS selects the review team;
- Atlantis approval requirements gate apply; and
- shared-module changes fan out to every dependent project.

## H. Important Terraform concepts

### Terraform state

Terraform state is a record of the objects Terraform manages. In this demonstration, it stores the `terraform_data.service` object and its metadata. State is not a Git backup and should not be committed.

### Remote state

Remote state stores state in a shared, access-controlled backend. It is essential when multiple runners or teams operate the same stack. The public demo uses a persisted local backend so it can run without cloud credentials; [State storage](state-backends.md) explains a migration to your own backend.

### State locking

Locking prevents two operations from modifying the same state concurrently. The optional S3 example enables `use_lockfile`. A production backend must support or be paired with a documented locking mechanism.

### Concurrent Terraform execution

Terraform protects state only when the backend supports locking. Atlantis adds project locks and serialized operations, but backend locking is still required for all runners, CI jobs, and laptops that might touch the same state.

### Terraform plan

`terraform plan` compares configuration with state and displays proposed changes. A plan does not guarantee that the matching `apply` will occur; a new commit should trigger a new review and plan.

### Terraform apply

`terraform apply` executes a reviewed plan or creates and applies a fresh plan. In this repository, Atlantis is the normal apply path.

### Infrastructure drift

Drift is the difference between recorded state and the real infrastructure target. The credential-free demo has no external provider target, but a production provider module can detect drift during plan or refresh operations.

### Policy checks

This repository's checks require recursive Terraform formatting and project validation. They are deterministic pre-plan checks, not a substitute for organization-specific security or compliance policy.

### CODEOWNERS

`CODEOWNERS` associates repository paths with review accounts or teams. It does nothing by itself until the GitHub branch is protected and review is required.

### Atlantis workflows

Atlantis receives a pull-request event, identifies changed projects, runs the server-side workflow, comments with results, holds project locks, and accepts an apply command after requirements pass.

## I. Troubleshooting

### Atlantis container not starting

Inspect the compose status and complete log:

```bash
docker compose --env-file atlantis/.env \
  -f atlantis/compose.yaml ps

docker compose --env-file atlantis/.env \
  -f atlantis/compose.yaml logs atlantis
```

Common causes:

- an unset value in `atlantis/.env`;
- a malformed `repos.yaml`;
- an incorrect repository allowlist;
- a Docker image build failure; or
- port 4141 already used by another process.

Check the port:

```bash
sudo ss -ltnp | grep ':4141'
```

Stop only the conflicting process after verifying that it belongs to you, then rebuild.

### GitHub webhook not reaching Atlantis

1. Test the public health URL from a separate network.
2. Confirm the VM firewall allows TCP 4141.
3. Confirm the provider or network firewall also allows it.
4. Confirm the GitHub Payload URL ends in `/events`.
5. Redeliver from **Recent Deliveries**.
6. Check Atlantis logs for the request.

A `401`, `403`, or signature error normally means the webhook secret differs from `ATLANTIS_GH_WEBHOOK_SECRET`.

### Authentication failures

- Confirm `ATLANTIS_GH_USER` owns the token.
- Confirm the token is active, not expired, and restricted to the intended repository.
- Confirm required pull-request, issue-comment, status, and repository permissions.
- Rotate the token if it may have been exposed; do not retry with a broad token.
- Restart Atlantis after changing `.env`.

### Terraform initialization failures

Run the failing root directly:

```bash
terraform -chdir=live/web/staging init -backend=false
terraform -chdir=live/web/staging validate
```

Replace the project path as needed. Confirm Terraform is exactly 1.17.2 and inspect the first error before changing backend or module files.

### State backend configuration errors

For the public demo, restore the tracked backend:

```hcl
terraform {
  backend "local" {}
}
```

For a remote backend, confirm bucket/object names, region, credentials, TLS, encryption, and object-list/read/write/delete permissions. Do not disable certificate or credential validation to bypass an error.

After changing backend type, initialize with review of the prompt:

```bash
terraform -chdir=live/web/staging init -migrate-state
```

Read the proposed source and destination before answering `yes`.

### State lock errors

Do not delete a lock merely because it exists. First determine whether Atlantis or another Terraform process is still running:

```bash
docker compose --env-file atlantis/.env \
  -f atlantis/compose.yaml ps
```

Check the backend's lock metadata and the associated process. Only use Terraform's `force-unlock` procedure after confirming the lock owner is no longer active:

```bash
terraform -chdir=REPLACE_WITH_PROJECT_PATH force-unlock REPLACE_WITH_LOCK_ID
```

That command removes the specified lock for that state and is not a normal recovery step.

### Permission issues

For Docker socket errors:

```bash
groups
docker ps
```

Log out and in after `usermod`, or run `newgrp docker`. Never make the Docker socket world-writable.

For GitHub permission errors, correct the token or branch-protection settings rather than committing credentials.

### Failed policy checks

Format all tracked Terraform:

```bash
terraform fmt -recursive
terraform fmt -check -recursive
```

Then validate the affected project:

```bash
terraform -chdir=REPLACE_WITH_PROJECT_PATH init -backend=false
terraform -chdir=REPLACE_WITH_PROJECT_PATH validate
```

Commit only after the checks pass.

### Terraform plan failures

- Read the complete Atlantis plan comment.
- Fix input validation errors in the matching `live/` project.
- Re-run the plan after pushing a corrected commit.
- Do not apply a plan from an outdated commit.
- Inspect backend and token permissions separately from Terraform syntax.

## J. Cleanup

### Stop Atlantis

Stop the container while preserving the named volume:

```bash
docker compose --env-file atlantis/.env \
  -f atlantis/compose.yaml down
```

This removes the Atlantis container and network. It does **not** remove the `atlantis-data` volume or the local repository.

### Stop and remove demo data

To remove containers, their network, and the named Atlantis data volume:

```bash
docker compose --env-file atlantis/.env \
  -f atlantis/compose.yaml down --volumes
```

This permanently removes Atlantis checkouts, locks, and local demo state stored in that volume. Inspect and confirm that no required infrastructure state is inside it before running the command.

### Remove temporary local files

From the repository root, remove generated Terraform directories only after stopping active Terraform operations:

```bash
find live -type d -name .terraform -prune -print
```

Inspect the printed paths, then remove each intended path explicitly, for example:

```bash
rm -rf live/web/staging/.terraform
```

The command removes generated providers/modules and initialization metadata for that one project, not configuration or source.

Remove ignored local plans and state only after confirming they are disposable:

```bash
find live -maxdepth 4 -type f \( -name '*.tfstate' -o -name '*.tfstate.*' -o -name '*.tfplan' -o -name '*.tfplan.*' \) -print
```

Delete only the exact files printed and reviewed.

### Clean up demo infrastructure safely

The tracked `terraform_data` workload creates no external infrastructure. After confirming the state is only the learning demo, a local or Atlantis destroy plan can remove its state object:

```bash
terraform -chdir=live/web/staging destroy
```

This command asks before acting and destroys only that project's Terraform-managed stateful record. If you added a real provider, inspect a destroy plan carefully and follow your organization's approval, backup, and recovery process instead.

### Remove temporary credentials

1. Delete or revoke the GitHub token.
2. Remove `atlantis/.env`.
3. Delete the webhook from the repository.
4. Revoke any optional backend credentials.
5. Remove copied credential helper entries from the VM if they are no longer needed.

Do not merely rename a secret file; revoke the credential at its source.

### Reset the demonstration

After `down --volumes`, rebuild and start:

```bash
docker compose --env-file atlantis/.env \
  -f atlantis/compose.yaml up --build -d
```

The demo starts with no prior Atlantis plans or local state. GitHub and the webhook remain unless you removed them separately.

## K. Learning roadmap

1. **Terraform modules:** add validated inputs and clear outputs, then version modules for controlled reuse.
2. **Remote state and locking:** move each `live/` root to an encrypted, least-privilege backend and test lock behavior.
3. **Atlantis workflows:** add environment-specific plan/apply controls without weakening approval.
4. **Policy as code:** replace the starter format/validate checks with organization-specific policy tests and keep them auditable.
5. **Team ownership:** connect CODEOWNERS, project paths, GitHub rules, and on-call responsibilities.
6. **Infrastructure drift:** schedule reviewed drift plans and establish a remediation process.
7. **Enterprise platform design:** add durable hosting, secrets management, least-privilege identities, observability, backup/restore, and disaster recovery.

## Security and history

This repository must never contain private keys, access keys, tokens, personal storage endpoints, or machine-specific credentials. Use [atlantis/.env.example](../atlantis/.env.example) and other `.example` templates as documentation only.

If a real secret was committed in the past, remove it from current files and revoke or rotate it at its source. Git retains old committed blobs, forks, caches, and mirrors, so deleting a file in the current commit does **not** remove it from history. This project does not rewrite Git history; coordinate an approved history-cleanup and rotation process separately.

The earlier repository version contained a personal public SSH key reference and provider-specific backend settings. The current files remove those references. Public keys are not private credentials, but their personal identity should not be retained in a public learning project.

## Validation scope

This repository's source files, Terraform format/validation, Atlantis YAML, links, and sensitive-pattern checks can be validated in a maintainer checkout. A full webhook round trip, Docker pull, GitHub token, firewall reachability, and apply cannot be proven without the reader's own GitHub repository and public Ubuntu VM. The installation guide therefore labels those as user-owned verification steps rather than claiming they were executed.
