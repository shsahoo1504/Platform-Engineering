# Architecture

Buildin10 separates Terraform's execution engine from the platform controls around it.

## Change flow

```mermaid
sequenceDiagram
    participant Team as Engineering team
    participant GitHub
    participant Atlantis
    participant Terraform
    participant State as State storage

    Team->>GitHub: Open or update pull request
    GitHub->>Atlantis: Send webhook
    Atlantis->>Atlantis: Select projects from atlantis.yaml
    Atlantis->>Terraform: init, format check, validate, plan
    Terraform->>State: Read and lock state
    Atlantis->>GitHub: Post policy and plan output
    Team->>GitHub: Review and approve
    Team->>Atlantis: Comment "atlantis apply"
    Atlantis->>GitHub: Check approval and mergeability
    Atlantis->>Terraform: Apply reviewed configuration
    Terraform->>State: Record new state
    Atlantis->>GitHub: Post result
```

## Component responsibilities

### GitHub

GitHub is the change record. Pull requests, reviews, CODEOWNERS, and branch protection determine which people reviewed a specific commit.

### Atlantis

Atlantis is the execution coordinator. It selects projects, runs workflows, comments plans, holds project locks, and checks approval requirements before apply.

### Terraform

Terraform evaluates desired configuration and state. `terraform_data` in this repository provides a safe stateful workload without an external provider.

### State

The tracked default is a local backend. Atlantis persists its checkout and that state in the `atlantis-data` Docker named volume. It is suitable for one demo server, not shared production use.

### Policy checks

The `policy-check` server-side workflow runs:

1. `terraform fmt -check -recursive ../../..`
2. `terraform validate`
3. `terraform plan`

The path is relative to each `live/` project and reaches the repository root, so formatting checks include the shared module.

### Ownership

`CODEOWNERS` maps `modules/`, `live/web/`, and `live/data/` to team handles. GitHub branch rules must require CODEOWNER review. Atlantis independently requires one approval, a mergeable pull request, and an up-to-date base.

## Scope boundary

The public repository does not define an infrastructure-provider account, cloud resources, or personal state backend. A production platform must add provider identities, remote state, secrets handling, observability, backups, recovery procedures, and organization-specific policy in separately reviewed configuration.
