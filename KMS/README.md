# Buildin10 Key Management Platform Demo

A single-VM demo of a Key Management Platform using HashiCorp Vault, Terraform, Ansible, Nginx, Prometheus and Grafana. Atlantis provides the Terraform pull-request workflow.

## Demo flow

1. An engineer creates a feature branch and changes Terraform under `KMS/terraform/`.
2. The engineer opens a pull request.
3. Atlantis detects the Terraform change and runs `terraform plan` for the `kms` project.
4. The plan is reviewed in the pull request. After the PR is mergeable, an authorized operator runs `atlantis apply -p kms`.
5. Terraform configures the Payments Vault policy, AppRole and PKI role.
6. After the change is merged and applied, Ansible runs from the trusted demo VM. It authenticates to Vault using AppRole, reads the Payments KV secret, requests a TLS certificate from Vault PKI, installs the certificate and key, updates the certificate status page and reloads Nginx.
7. Prometheus/Blackbox Exporter probes the HTTPS endpoint; Grafana displays availability and certificate expiry.

Atlantis is the Terraform control-plane workflow. Ansible is the workload deployment step. Keep these separate: PR validation and planning must not expose Vault credentials to untrusted pull-request code.


## Architecture diagrams

The diagrams below show the platform components and the two main flows: how a team creates and delivers a secret, and how the platform deploys and monitors a TLS certificate. They are kept in Mermaid so they remain readable in GitHub and can be updated alongside the code.

### Key and certificate management platform

```mermaid
flowchart TB
  subgraph TEAM["Platform team — configure through code"]
    TF["Git repository<br/>teams/payments.tf · pki-roles.tf · policies.tf"]
    CI["GitHub Actions / Terraform<br/>PR: plan → review → apply"]
    TF --> CI
  end

  subgraph VAULT["HashiCorp Vault"]
    KV["KV Secrets<br/>kv/prod/payments/*"]
    PKI["PKI Engine<br/>Intermediate CA<br/>role: payments-web"]
    ACCESS["Policies + AppRole<br/>ansible-payments"]
    AUDIT["Audit log"]
    KV --- AUDIT
    PKI --- AUDIT
    ACCESS --- AUDIT
  end

  ROOT["Offline Root CA"] -->|"Signs intermediate CA once"| PKI
  CI -->|"1. Creates roles, policies and KV path"| VAULT

  subgraph ANSIBLE["Ansible"]
    CONTROL["Ansible control node"]
    ISSUE["issue-cert.yml"]
    DROP["drop-secrets.yml"]
    CONTROL --> ISSUE --> DROP
  end
  ANSIBLE -->|"2. AppRole login; read secrets; issue certificate"| VAULT

  subgraph VM["Website VM — Ubuntu"]
    NGINX["Nginx"]
    CERT["/etc/ssl/payments<br/>private key: 0600"]
    TMP["/run/secrets<br/>tmpfs"]
    NGINX --- CERT
    NGINX --- TMP
  end
  DROP -->|"3. Install certificate, key and secrets; reload Nginx"| VM
  BROWSER["Customer browser"] <-->|"HTTPS"| NGINX

  subgraph MON["Monitoring"]
    BLACKBOX["Blackbox Exporter"]
    DASH["Expiry dashboard"]
    ALERT["Alertmanager<br/>alert under 14 days"]
    BLACKBOX --> DASH --> ALERT
  end
  VM -->|"4. Probe TLS expiry"| BLACKBOX

  NOTE1["Terraform creates roles and policies — never certificates"]
  NOTE2["Intermediate CA private key stays inside Vault"]
  NOTE3["Secrets on tmpfs; private key file mode 0600"]
  NOTE1 -.-> CI
  NOTE2 -.-> PKI
  NOTE3 -.-> VM
```

**Important boundaries**

- Terraform configures Vault roles, policies, AppRole and paths. It does not issue workload certificates.
- The offline Root CA signs the intermediate CA. The intermediate CA private key stays in Vault.
- Ansible authenticates with AppRole, reads the required secret and requests the certificate from the Vault PKI engine.
- The website VM receives the certificate and private key. The private key is protected with mode `0600`; runtime secrets are placed on tmpfs.
- Blackbox Exporter probes the HTTPS endpoint and feeds certificate-expiry monitoring.

### How a secret gets created and delivered

This is the team-facing workflow. Git stores the access rules and paths; Vault stores the secret value.

```mermaid
flowchart TD
  A["1. Payments team<br/>Add KV path and policy in teams/payments.tf"]
  B["2. Pull request<br/>Review → Terraform plan → apply"]
  C["Vault now has<br/>kv/prod/payments/* and the policy"]
  D["3. Team writes the value into Vault<br/>vault kv put kv/prod/payments/app db_password=..."]
  E["4. Ansible logs in with AppRole<br/>and reads the secret"]
  F["5. Ansible writes the secret on the VM<br/>/run/secrets/db_password<br/>tmpfs · mode 0600"]
  G["6. Application reads the file"]
  A --> B --> C --> D --> E --> F --> G
  G -. "Rotate: write a new Vault version<br/>and rerun the playbook" .-> D
  D -. "Secret value never enters Git" .-> G
```

### Secret delivery — runtime view

A compact view of the same delivery path, useful when explaining only the runtime sequence.

```mermaid
flowchart LR
  TEAM["Payments team"] -->|"Writes value"| VAULT["Vault KV v2<br/>kv/prod/payments/app"]
  ANSIBLE["Ansible control node"] -->|"AppRole authentication"| VAULT
  VAULT -->|"Reads secret"| ANSIBLE
  ANSIBLE -->|"Writes secret to tmpfs<br/>mode 0600"| VM["Website VM"]
  VM --> APP["Application reads secret"]
  APP -. "Rotate: update Vault value<br/>and rerun playbook" .-> VAULT
  GIT["Git / Terraform<br/>paths and policies only"] -. "No secret values" .-> VAULT
```


## Repository layout

- `atlantis.yaml` — Atlantis project and autoplan configuration.
- `KMS/terraform/` — Vault policy, AppRole and PKI role resources.
- `KMS/ansible/` — inventory, collection requirements and Payments deployment playbook.
- `KMS/COPILOT_RECREATE_PROMPT.md` — detailed prompt for GitHub Copilot to inspect this repository and guide a fresh recreation.

## Demo environment and runtime paths

The reference demo was built on one Ubuntu 24.04 VM. For a clean recreation, clone the repository to `/opt/buildin10/repo`:

```bash
sudo mkdir -p /opt/buildin10
sudo chown "$USER":"$USER" /opt/buildin10
git clone https://github.com/shsahoo1504/Platform-Engineering.git /opt/buildin10/repo
cd /opt/buildin10/repo
```

The playbook expects these runtime paths:

- Vault API: `http://127.0.0.1:8200`
- AppRole Role ID: `/opt/buildin10/vault/payments-role-id`
- AppRole Secret ID: `/opt/buildin10/vault/payments-secret-id`
- Certificate directory: `/opt/buildin10/certs`
- Nginx web root: `/var/www/payments`
- Certificate status script: `/opt/buildin10/ansible/update-cert-status.sh`
- Ansible virtual environment used in the reference demo: `/opt/buildin10/ansible-venv`

Create runtime directories and protect credentials. Do not commit AppRole files, tokens, private keys, certificates, Terraform state or environment files.

## Atlantis setup

Atlantis runs on the demo VM as a dedicated, unprivileged `atlantis` service account. The reference service listens on port `4141`; its public URL must be reachable by GitHub for webhook delivery. Use HTTPS and restrict access to the UI in a real deployment.

### 1. GitHub integration

Create a dedicated GitHub identity or GitHub App for Atlantis with access only to this repository. Configure the required repository permissions for reading repository contents and pull requests, posting PR comments/statuses, and checking mergeability. Create a webhook on the repository that points to the externally reachable Atlantis URL plus `/events`. Subscribe to pull-request and push events.

Store the GitHub credential and webhook secret in a root-readable service environment file, for example `/etc/atlantis/atlantis.env`. Do not put either value in the repository, shell history, README, screenshots or PR comments. Restrict file permissions (for example, owner root and mode `0600`) and make the Atlantis service load this file.

### 2. Atlantis server

Install a pinned Atlantis release on the VM and run it under the dedicated `atlantis` user. Configure:

- the externally reachable Atlantis URL;
- the repository allowlist, limited to `github.com/shsahoo1504/Platform-Engineering`;
- the GitHub username/token or GitHub App credentials;
- the webhook secret;
- the repository config file at the repository root (`atlantis.yaml`);
- a persistent Atlantis data directory owned by the `atlantis` user.

Run Atlantis as a systemd service and verify the service is healthy before adding the webhook. Keep the Vault API bound to localhost. Atlantis needs network access to Vault from the VM, but do not expose Vault port 8200 publicly.

### 3. Project configuration

The repository's `atlantis.yaml` defines one project:

- Project: `kms`
- Terraform directory: `KMS/terraform`
- Workspace: `default`
- Autoplan: enabled for changes to Terraform files and variable files
- Apply requirement: PR must be mergeable

Atlantis automatically plans changes in this project. Review the plan in the PR. Apply only after checking the complete plan and confirming the PR is in the expected state.

### 4. Vault credentials for Atlantis

The Terraform Vault provider reads `VAULT_ADDR` and `VAULT_TOKEN` from the process environment. Supply these to the Atlantis service through its protected environment file or a supported secret manager. Use a dedicated, short-lived or renewable token with only the capabilities Terraform needs. Do not use the Vault root token for routine Atlantis operation.

The Ansible deployment uses AppRole credentials stored in protected files on the VM. Those credentials are separate from Atlantis' Terraform provider token.

### 5. Terraform state: important recreation detail

The reference demo's Atlantis output showed each pull request using its own checkout/state directory (for example, the directory containing the PR number). A new PR can therefore show existing Vault objects as `3 to add`, even when those objects already exist in Vault. This is a state-management issue, not proof that the objects are missing.

For a fresh recreation, choose and configure a persistent remote Terraform backend with locking before using Atlantis for ongoing changes. Keep one canonical state for the `kms` project; do not rely on a PR checkout's local state as the long-term source of truth.

If adopting an already-populated Vault instance, import each existing object into the canonical state exactly once:

```bash
terraform import vault_policy.payments payments
terraform import vault_approle_auth_backend_role.payments auth/approle/role/payments
terraform import vault_pki_secret_backend_role.payments pki/roles/payments
```

Run imports from the configured Terraform project directory with the same backend and credentials used by Atlantis. First inspect the state with `terraform state list`; never import an address that is already managed. Do not remove state entries or delete Vault objects just to get a clean plan. If a resource was created by a partially failed apply, reconcile/import it before the next apply.

Expected steady-state plans should show only the intended change. Stop and investigate if the plan unexpectedly proposes to recreate the policy, AppRole or PKI role.

## Vault and Ansible prerequisites

Before running the playbook, the Vault instance must have:

- KV v2 mounted at `kv`, with the Payments application secret at `kv/prod/payments/app`;
- AppRole auth enabled and a `payments` role configured with the policy needed to read that secret and issue a certificate;
- PKI mounted at `pki`, with an issuing CA and a `payments` role;
- the PKI role allowing the exact certificate name `payments.internal`. In Terraform this requires `allowed_domains = ["payments.internal"]` and `allow_bare_domains = true` for a certificate whose common name is exactly `payments.internal`.

The playbook reads AppRole credentials from the protected files listed above. Generate the Secret ID on the VM and write it directly to the protected file; do not print it or paste it into chat or logs.

Install the pinned Ansible core version in a virtual environment and install the collections listed in `KMS/ansible/requirements.yml`. The reference environment used Ansible Core 2.21.7.

## Deploy after Terraform apply

Run on the Ubuntu VM, from the repository root:

```bash
cd /opt/buildin10/repo
export VAULT_ADDR=http://127.0.0.1:8200
/opt/buildin10/ansible-venv/bin/ansible-playbook -i KMS/ansible/inventory.ini KMS/ansible/deploy-payments.yml
```

Verify the issued certificate:

```bash
openssl x509 -in /opt/buildin10/certs/payments-fullchain.crt -noout -subject -issuer -dates -serial
```

Then open the Payments application page and confirm the certificate details and deployment timestamp. Finally, check the Prometheus and Grafana views.

## Local validation

Run from the repository root:

```bash
terraform fmt -check -recursive KMS/terraform
terraform -chdir=KMS/terraform init -backend=false
terraform -chdir=KMS/terraform validate
/opt/buildin10/ansible-venv/bin/ansible-galaxy collection install -r KMS/ansible/requirements.yml
/opt/buildin10/ansible-venv/bin/ansible-playbook --syntax-check -i KMS/ansible/inventory.ini KMS/ansible/deploy-payments.yml
```

## Security notes

- Never commit Vault root tokens, unseal keys, AppRole Secret IDs, private keys, certificates, Terraform state or real tfvars.
- PR validation must not receive production or demo Vault credentials.
- Run deployment only from a trusted VM after the Terraform change has been reviewed and applied.
- Keep Vault API bound to localhost; expose only a protected UI proxy if needed.
- Rotate any credentials exposed during initial lab setup before recording or sharing the environment.
