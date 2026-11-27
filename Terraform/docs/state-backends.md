# State storage and locking

## Default demonstration backend

Each Terraform project in `live/` contains:

```hcl
terraform {
  backend "local" {}
}
```

Atlantis runs inside Docker and persists its data directory in the `atlantis-data` named volume. This makes the demo reproducible with no storage account. It is intentionally limited:

- one Atlantis server is expected;
- local state is not an organization-wide source of truth;
- volume backups and recovery must be managed separately;
- other runners must not apply the same project; and
- deleting the volume deletes its state.

## Optional remote backend

Use a remote backend when state must be shared, protected, backed up, and locked across runners. The repository includes [remote-backend.s3.tf.example](examples/remote-backend.s3.tf.example), which deliberately contains placeholders only.

To adopt it:

1. Create the storage object in an account controlled by your organization.
2. Restrict object read, write, delete, and lock-file operations to the Atlantis identity.
3. Enable encryption, versioning, public-access blocking, and audit logging.
4. Give every Atlantis project a unique object key.
5. Replace an environment's `backend.tf` with the example and supply real values only in local, approved configuration.
6. Provide credentials through the runtime identity or a protected environment mechanism. Do not commit them.
7. Review a state migration:

```bash
terraform -chdir=live/web/staging init -migrate-state
```

Answer `yes` only after confirming the source and destination paths. Migrate and test one non-critical project before changing the other roots.

## Locking

The S3 backend example sets `use_lockfile = true`, which uses an adjacent lock file for Terraform 1.10 and newer. The backend identity must be able to create and remove that object.

Locking does not replace review or Atlantis project locks. It is the final defense when two independent Terraform processes try to write the same state.

If Terraform reports a lock:

1. identify the lock owner;
2. confirm the associated plan or apply is not still active;
3. retry after it completes;
4. only use `force-unlock` with a verified lock ID and owner approval.

Never make a blocked plan proceed by deleting the complete state object.
