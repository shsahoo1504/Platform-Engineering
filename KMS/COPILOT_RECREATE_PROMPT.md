# Copilot recreation prompt — Buildin10 Key Management Platform

Copy this prompt into GitHub Copilot Chat after opening the `Platform-Engineering` repository. Ask Copilot to work in Agent mode if available. Do not give Copilot live credentials, tokens, unseal keys, Secret IDs, private keys or production data.

---

You are helping me recreate the Buildin10 Key Management Platform demo from this repository. The goal is a reproducible, single-Ubuntu-VM lab that demonstrates a production-style control plane and workload deployment flow using HashiCorp Vault, Terraform, Atlantis, Ansible, Nginx, Prometheus and Grafana.

## How to work

1. First inspect the repository, especially `KMS/README.md`, `atlantis.yaml`, all files under `KMS/terraform/` and `KMS/ansible/`, and any related scripts or monitoring configuration. Treat the repository as the source of truth. Do not assume files or variables exist until you inspect them.
2. Explain the target architecture and identify what is already implemented versus missing. Do not overwrite working files or change unrelated projects.
3. Produce a complete prerequisites and version matrix. For every pinned version (Vault, Terraform, Atlantis, Vault provider, Ansible Core, Ansible collections, Docker images and exporters), verify that the release/artifact exists before recommending it. Give a one-line verification command for each version. If a version cannot be verified, state that clearly and choose a verified compatible version.
4. Give me a numbered implementation plan and the total number of steps. Execute in batches of no more than five steps, then stop and wait for my confirmation before continuing.
5. Every command must say where it runs: Ubuntu VM, Mac/laptop, or GitHub PR comment. Prefer one-line shell commands. Do not use backslash-continued shell commands.
6. Before changing a file, inspect its current content. Preserve existing working behavior and explain the exact intended diff. Make changes in the repository, not by editing a separate copy on the VM.
7. Never invent successful results. After each stage, provide the exact command or UI action I should use to verify it.

## Target architecture

- One Ubuntu 24.04 VM hosts Vault, Atlantis, Ansible runtime, Nginx, Prometheus, Grafana and the demo Payments app.
- Vault API listens only on localhost at `127.0.0.1:8200`. Do not expose port 8200 publicly.
- Atlantis listens on port 4141 and receives GitHub webhooks through a protected public HTTPS endpoint.
- GitHub PRs trigger Atlantis plans for the `kms` Terraform project in `KMS/terraform`.
- Terraform manages the Payments Vault policy, AppRole and PKI role.
- Ansible runs only from the trusted VM after the reviewed Terraform change is applied. It authenticates with AppRole, reads the Payments KV secret, issues a short-lived certificate from Vault PKI, deploys it and reloads Nginx.
- Prometheus/Blackbox Exporter probes the HTTPS app endpoint. Grafana displays availability and certificate expiry and supports alerting.

## Atlantis requirements

- Use a dedicated unprivileged Linux service account and systemd service.
- Restrict the repo allowlist to this repository.
- Configure the public Atlantis URL, GitHub credential or GitHub App, webhook secret, repository config path and persistent data directory.
- Store credentials in a protected service environment file or secret manager. Never commit secrets or include them in generated files.
- Configure `atlantis.yaml` with project name `kms`, directory `KMS/terraform`, workspace `default`, autoplan for Terraform changes and a mergeable apply requirement.
- Explain GitHub repository permissions and webhook events required.
- Use a persistent remote Terraform backend with state locking for the canonical project state. Do not treat per-PR local checkout state as canonical. Explain backend bootstrap and recovery safely.
- For an existing Vault instance, inspect Terraform state before import. Import existing policy, AppRole and PKI role only if they are not already managed. Never delete Vault resources or state to work around an import conflict.
- A failed apply can partially create resources. Reconcile actual Vault resources and Terraform state before retrying.
- Do not expose Vault credentials to untrusted PR code. Keep plan/apply permissions and PR trust boundaries explicit.

## Vault and PKI requirements

- Explain Vault initialization, unseal, audit logging, TLS/UI access and backup/recovery for a lab.
- Configure KV v2, a Payments policy, AppRole and PKI issuing role.
- The app requests a certificate with common name `payments.internal`. The PKI role must have `allowed_domains = ["payments.internal"]` and `allow_bare_domains = true`; `allow_subdomains = true` alone does not allow the exact bare domain.
- Use least-privilege policies. Do not use root token for normal Terraform or Ansible operations.
- Generate AppRole Secret IDs directly into protected files with restrictive permissions. Never echo or log secret values.

## Ansible requirements

- Use the repository's existing playbook and inventory as the starting point.
- Pin Ansible Core in a Python virtual environment and install the exact collections from `KMS/ansible/requirements.yml`.
- Keep `no_log: true` on secret-bearing tasks. If debugging an HTTP 400, show a safe way to capture the Vault error without printing AppRole credentials, tokens, private keys or returned certificate private keys.
- Deploy the certificate and key with restrictive permissions, update the status page and reload Nginx.
- Include certificate verification with OpenSSL.

## Monitoring requirements

- Inspect existing monitoring files before proposing changes.
- Configure Blackbox Exporter, Prometheus scrape/alert rules and Grafana dashboards for HTTPS availability and certificate expiry.
- Keep the alert threshold below the renewal threshold and explain the relationship.
- Pin and verify every container image tag.

## Deliverables

1. A clear architecture and data-flow explanation.
2. A prerequisites/version table with verification commands.
3. An updated `KMS/README.md` with complete clean-room setup, Atlantis/GitHub integration, Terraform state guidance, deployment, verification, cleanup and troubleshooting.
4. Any missing scripts or configuration, created only after inspecting the current repository and preserving its conventions.
5. A validation checklist with expected results.
6. A safe teardown procedure that does not accidentally destroy Vault data or production resources.

Do not claim the lab is fully reproducible until every documented command and dependency has been checked. Flag any manual step that cannot be automated. Start by auditing the repository and reporting the gaps; do not immediately rewrite everything.
