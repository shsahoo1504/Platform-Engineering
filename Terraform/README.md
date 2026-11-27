# Buildin10 Terraform Platform

A public, provider-neutral demonstration of how teams can manage infrastructure changes through Terraform and Atlantis.

The demo follows this workflow:

**GitHub Pull Request → Atlantis Plan → Policy Checks → Approval → Terraform Apply**

## Video

- [Terraform and Atlantis walkthrough](https://youtu.be/IwlKsIsUGNI)
- [Platform Engineering playlist](https://www.youtube.com/playlist?list=PLByK8VFfz1YA)

## What is included

- reusable service module under `modules/`
- web and data team environments under `live/`
- Atlantis projects and approval requirements
- policy checks for formatting and validation
- CODEOWNERS examples for team ownership
- local state for a credential-free demonstration
- optional remote-state example

The tracked demo uses Terraform's built-in `terraform_data` resource. It creates no paid cloud infrastructure and requires no cloud credentials.

## Repository structure

- `modules/` — reusable Terraform modules
- `live/` — team and environment configurations
- `atlantis/` — Docker, Compose, and server policy configuration
- `docs/` — architecture, state, and complete setup guides
- `atlantis.yaml` — Atlantis project definitions
- `CODEOWNERS` — example review ownership

![Terraform and Atlantis demo architecture](Images/Terraform%20and%20Atlantis%20Demo%20Architecture.png)

## Quick start

Requirements:

- Ubuntu 24.04 VM
- 2 vCPU and 4 GB RAM
- Git, Docker Compose, and Terraform 1.17.2
- GitHub account and restricted GitHub token
- inbound TCP 4141 for the learning demo

```bash
git clone https://github.com/REPLACE_WITH_GITHUB_OWNER/Platform-Engineering.git
cd Platform-Engineering/Terraform

terraform fmt -check -recursive

for project in \
  live/web/staging \
  live/web/prod \
  live/data/prod
do
  terraform -chdir="$project" init -backend=false
  terraform -chdir="$project" validate
done

cp atlantis/.env.example atlantis/.env
```

Replace every `REPLACE_WITH_*` value in `atlantis/.env` and `CODEOWNERS`. Then follow the complete guide to configure the webhook and start Atlantis.

## Documentation

- [Complete installation and demo guide](docs/complete-guide.md)
- [Architecture](docs/architecture.md)
- [State storage and locking](docs/state-backends.md)
- [Optional remote backend example](docs/examples/remote-backend.s3.tf.example)

## Important

Never commit `.env`, state files, plans, private keys, tokens, or real provider credentials. Remote state and cloud providers must be configured by the learner in their own account.
