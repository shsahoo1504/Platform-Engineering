# Buildin10 Platform Engineering

A hands-on platform engineering learning repository for building the infrastructure control plane and the developer experience around it.

## Watch the series

- [Platform Engineering playlist](https://www.youtube.com/playlist?list=PLByK8VFfz1YA)
- [Buildin10 YouTube channel](https://youtube.com/@BuildIn10?sub_confirmation=1)

## What this repository covers

Platform engineering turns a collection of infrastructure and delivery tools into a supported product for engineering teams. This repository demonstrates that product from two connected perspectives:

- **Infrastructure changes as a controlled platform:** Terraform defines desired infrastructure, while GitHub pull requests and Atlantis standardize planning, review, approval, and apply.
- **Application delivery as self-service:** Backstage gives developers a portal for discovery and service creation, while GitHub Actions, GHCR, Argo CD, and Kubernetes deliver the resulting workloads through GitOps.

```mermaid
flowchart LR
    Teams["Engineering teams"] --> Portal["Backstage developer portal"]
    Teams --> PR["GitHub pull requests"]
    Portal --> GitHub["GitHub repositories"]
    PR --> Atlantis["Atlantis"]
    Atlantis --> Terraform["Terraform platform"]
    GitHub --> Actions["GitHub Actions"]
    Actions --> Registry["GHCR container registry"]
    GitHub --> Argo["Argo CD / GitOps"]
    Registry --> Argo
    Argo --> Kubernetes["Kubernetes workloads"]
```

## Projects

### Terraform platform

[`Terraform/`](Terraform/) is the Infrastructure as Code platform demonstration.

It includes:

- reusable Terraform modules;
- separate web and data team environments;
- GitHub pull-request planning through Atlantis;
- formatting and validation policy checks;
- CODEOWNERS-based team ownership;
- approval-controlled Terraform apply;
- provider-neutral local state for a reproducible learning environment; and
- examples and guidance for connecting an organization-owned remote backend.

Start with the [Terraform project README](Terraform/README.md).

![Terraform and Atlantis demonstration architecture](Terraform/Images/Terraform%20and%20Atlantis%20Demo%20Architecture.png)

### Backstage internal developer platform

[`Backstage/`](Backstage/) demonstrates the end-to-end internal developer platform experience:

```text
Developer → Backstage → GitHub → GitHub Actions → GHCR → GitOps → Argo CD → Kubernetes
```

It includes:

- a Backstage software catalog;
- a software template for creating services;
- GitHub Actions image publishing;
- GitOps application manifests;
- Argo CD reconciliation;
- Kubernetes RBAC and runtime visibility; and
- complete setup, validation, troubleshooting, and cleanup guides.

Start with the [Backstage project README](Backstage/README.md).

![Buildin10 Backstage platform architecture](Backstage/docs/images/buildin10-architecture.png)

## Repository structure

```text
.
|-- README.md
|-- Terraform/
|   |-- README.md
|   |-- modules/
|   |-- live/
|   |-- atlantis/
|   |-- docs/
|   `-- Images/
`-- Backstage/
    |-- README.md
    |-- catalog/
    |-- config/
    |-- docs/
    |-- gitops/
    |-- infra/
    |-- scripts/
    |-- services/
    `-- templates/
```

## Learning paths

Choose the path that matches your goal:

1. **Learn infrastructure automation:** begin with Terraform modules, state, Atlantis, review, and apply.
2. **Learn developer self-service:** begin with Backstage catalog discovery and software templates.
3. **Learn delivery engineering:** follow GitHub Actions, container publication, GitOps, and Argo CD.
4. **Learn enterprise platform design:** study ownership, policy enforcement, security boundaries, observability, and operational recovery across both projects.

## Safety

- Use a fresh Ubuntu VM or disposable learning environment.
- Never commit tokens, passwords, private keys, or local environment files.
- Replace every `REPLACE_WITH_*` and `YOUR_*` placeholder.
- Review Terraform plans and deployment manifests before applying them.
- Follow each project's cleanup guide before deleting local data or demo infrastructure.

## Connect

- [YouTube: Buildin10](https://youtube.com/@BuildIn10?sub_confirmation=1)
- [LinkedIn](https://www.linkedin.com/in/shubham-s-sahoo/)
- [Linktree](https://linktr.ee/1504shubham)
- [Mentoring](https://topmate.io/shubham_suraj_sahoo)
- [Support](https://www.buymeacoffee.com/1504shubhaq)
