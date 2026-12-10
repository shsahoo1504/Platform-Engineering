# Buildin10 Key Management Platform Demo

A single-VM demo of a Key Management Platform using HashiCorp Vault, Terraform, Ansible, Nginx and Prometheus/Grafana.

## Demo flow

1. Engineer creates a feature branch and changes Terraform or Ansible under `KMS/`.
2. Engineer opens a pull request.
3. GitHub Actions runs Terraform formatting/validation and Ansible syntax validation.
4. Reviewer inspects and approves the change; merge to `main`.
5. On the demo VM, pull the merged change and run the Ansible deployment.
6. Ansible authenticates to Vault using AppRole, reads the Payments KV secret, requests a TLS certificate from Vault PKI, installs the certificate and key, updates the certificate status page and reloads Nginx.
7. Prometheus/Blackbox Exporter probes the HTTPS endpoint; Grafana displays availability and certificate expiry.

PR workflows validate code only. They do not receive Vault credentials and do not deploy unreviewed pull-request code.

## Current demo environment

The demo was built on one Ubuntu 24.04 VM. The following paths are expected by the playbook:

- Vault API: `http://127.0.0.1:8200`
- AppRole Role ID: `/opt/buildin10/vault/payments-role-id`
- AppRole Secret ID: `/opt/buildin10/vault/payments-secret-id`
- Certificate directory: `/opt/buildin10/certs`
- Nginx web root: `/var/www/payments`
- Certificate status script: `/opt/buildin10/ansible/update-cert-status.sh`

The AppRole files and generated certificate/private key are local runtime material. Never commit them.

## Deploy after merge

On the VM:

```bash
cd /opt/buildin10/repo
git pull --ff-only origin main
export VAULT_ADDR=http://127.0.0.1:8200
/opt/buildin10/ansible-venv/bin/ansible-playbook \
  -i KMS/ansible/inventory.ini KMS/ansible/deploy-payments.yml
```

The playbook expects the existing Vault AppRole, KV v2 secret at `kv/prod/payments/app`, and PKI role `payments` to be configured.

## Terraform

Terraform manages the Payments policy, AppRole and PKI role. It authenticates using `VAULT_ADDR` and `VAULT_TOKEN`; do not put tokens in Terraform files or tfvars.

```bash
cd KMS/terraform
export VAULT_ADDR=http://127.0.0.1:8200
export VAULT_TOKEN="$(vault token lookup -format=json >/dev/null && vault token create -policy=root -ttl=15m -field=token)"
terraform init
terraform plan
```

The demo VM already has these Vault objects from the manual bootstrap. Before the first `terraform apply`, import existing objects into state rather than trying to create duplicates:

```bash
terraform import vault_policy.payments payments
terraform import vault_approle_auth_backend_role.payments auth/approle/role/payments
terraform import vault_pki_secret_backend_role.payments pki/roles/payments
```

Use a short-lived, least-privilege token for routine Terraform work. The example root-policy token command above is for an isolated lab only; do not use it for a shared or production environment.

## Local validation

```bash
terraform fmt -check -recursive KMS/terraform
terraform -chdir=KMS/terraform init -backend=false
terraform -chdir=KMS/terraform validate
ansible-galaxy collection install -r KMS/ansible/requirements.yml
ansible-playbook --syntax-check -i KMS/ansible/inventory.ini KMS/ansible/deploy-payments.yml
```

## Security notes

- Never commit Vault root tokens, unseal keys, AppRole Secret IDs, private keys, certificates, Terraform state or real tfvars.
- PR validation runs on GitHub-hosted runners without Vault access.
- Run deployment only from the trusted demo VM after merge.
- Keep Vault API bound to localhost; use the Nginx IP-restricted UI proxy.
- Rotate any credentials that were exposed during initial lab setup before recording or sharing the environment.
