# Notes production

Public origin: `https://notes.api-api-api.com`. Argo Application: `apps-notes-portal`,
namespace `apps`. The existing public Gateway terminates wildcard TLS and
ExternalDNS discovers the HTTPRoute. No additional ingress controller or certificate
is installed. FastAPI serves the locked React build and API from one origin.

This is an explicitly approved production-only application: source `main` passes
parallel backend/frontend checks, publishes an amd64 image through the pinned
`build-and-stage.yaml` reusable workflow, commits its immutable Harbor digest here,
and waits for the exact Argo release. Source repository:
`https://github.com/anomaly51/notes-portal` (private). No production credential is kept
in the source repository, workflow, Helm values or container image.

## Initial activation

1. Confirm the existing Vault is initialized, unsealed, Ready, and its Argo
   Application is Healthy/Synced. An unseal is a separately authorized shared
   runtime operation; do not reset, reinitialize or change shared Vault configuration.
2. Provision only the Notes Vault policies/roles shown below and populate
   `kv/apps/notes-portal/env`. Confirm the existing registry secret path is present.
3. Commit this chart, then pin `_release.revision` to that full chart commit in a
   second commit. Push both commits together after backend/security and secret
   preparation are approved. Keep `replicas: 0`, `routes.enabled: false`, and
   `backup.suspend: true` during bootstrap. Argo creates the database and retained
   storage, without a public route.
4. Enable source repository variable `NOTES_DEPLOY_ENABLED=true`. Push the tested
   source to `main`; the immutable image release is recorded automatically. The
   source CI cannot change the chart pin, route, replicas or Vault paths.
5. Restore the reviewed source data into the dedicated `notes` database using the
   `notes` role. Never import or truncate a different database. Preserve original IDs
   and verify table counts and representative records before activation.
6. Commit `replicas: 1` while the route stays off. Check API startup and database
   readiness through read-only Kubernetes/Argo inspection. Use port forwarding for
   authenticated owner and bearer checks. Probes send the configured public Host.
   Set `backup.validationRun` to a unique short suffix. Its wave-1 Sync hook uses
   exactly the CronJob pod template, waits for the API and database, and verifies a
   real retained-PVC dump by restoring it in an isolated ephemeral PostgreSQL.
   If this is the only values change, Argo may remain Synced because hooks do not
   create a normal resource diff. After the generated Application contains the
   committed suffix, request a Notes-only sync at its current pinned Git revision
   through Argo CD to execute the hook.
7. Commit `routes.enabled: true` and `backup.suspend: false` after the migrated data
   and authentication are verified. Check the public HTTPRoute is Accepted and
   ResolvedRefs, HTTPS works, anonymous reads fail, login works, and Argo reports
   Healthy/Synced at the recorded digest.
   Clear `backup.validationRun` after its successful Job and dump/checksum/marker
   are verified. The completed hook Job retains logs for seven days; future
   verification runs use a fresh suffix and still deploy through GitOps.

All Kubernetes resources are deployed through Argo/GitOps. Do not use `kubectl apply`,
`kubectl create job`, manual scale, or edit live resources. Data import through an
authorized PostgreSQL session is separate from Kubernetes resource deployment.

## Vault bootstrap

Authenticate using the existing primary Vault login. The existing local CLI token
file is `~/.vault-token`; do not display it or copy it into GitHub secrets. A local
`kubectl port-forward` to the existing Vault service may provide `VAULT_ADDR` if the
internal hostname is unavailable. Keep shell tracing disabled.

After reviewing these files against the current shared roles:

```sh
vault policy write notes-portal apps/notes-portal/runtime-policy.hcl
vault write auth/kubernetes/role/notes-portal @apps/notes-portal/runtime-role.json
vault policy write gitops-notes-portal apps/notes-portal/ci-policy.hcl
vault write auth/github/role/gitops-notes-portal @apps/notes-portal/ci-role.json
```

Runtime Kubernetes authentication is restricted to service account `notes-portal` in
namespace `apps`, audience `vault`, and only `kv/data/apps/notes-portal/env` plus the
existing registry pull credentials at `kv/data/apps/registry`. The CI role binds
the exact source repository, main/push, audience `gitops-ci`, and pinned reusable
workflow identity. CI can read only `ci/harbor-applications`, `ci/github-app` and
`ci/argocd-status`; it has no runtime secrets or production sync credential.

Store these keys at **`kv/apps/notes-portal/env`** through a protected stdin/SDK write
with logging disabled. Generate unique random database passwords and an MCP token;
do not put passwords in shell arguments or a plaintext environment file.

| Key | Consumer / format |
| --- | --- |
| `POSTGRES_PASSWORD` | Dedicated PostgreSQL administrator; never exposed to API |
| `DATABASE_PASSWORD` | Non-superuser `notes` database role; also the dump reader |
| `DATABASE_URL` | `postgresql+psycopg://notes:<URL-encoded DATABASE_PASSWORD>@notes-portal-postgres:5432/notes` |
| `PORTAL_OWNER_EMAIL` | Single owner login email |
| `PORTAL_PASSWORD_HASH` | Output format from `uv run python -m app.auth hash-password` |
| `PORTAL_MCP_TOKEN` | Optional scoped bearer token, random and at least 32 characters |

The API receives only its specific secret keys. Database initialization creates
`notes` with `NOSUPERUSER NOCREATEDB NOCREATEROLE`. Its password is applied only when
the retained PGDATA is first initialized; changing Vault does not rotate an
existing PostgreSQL role. Coordinate role rotation and `DATABASE_URL` together.
No `SESSION_SECRET` is needed; session tokens are hashed in PostgreSQL.

## Backups and recovery

The dedicated database PVC (`5Gi`) and backup PVC (`20Gi`) use the existing
`nfs-csi` StorageClass, whose reclaim policy is Retain. Both claims also have
`Delete=false,Prune=false`. Deleting the Application is not a data-deletion request.
The database image is pinned to a PostgreSQL 17 Alpine digest.

At 02:17 Europe/Kyiv each day, the CronJob:

- creates a consistent custom-format `pg_dump` using the application role;
- restores it completely into an isolated PostgreSQL instance on `emptyDir`, with
  no TCP listener, and verifies the portal tables can be queried;
- verifies SHA-256 and byte lengths for every restored library file, including
  recoverable deleted files, before publishing a verified backup;
- retains the dump, SHA-256 checksum, and `.verified` marker only after success;
- deletes backups older than 30 days only after a fresh backup passes verification.

Failed dumps/restores fail the Job and preserve prior verified backups. Review failed
Jobs and the age of the newest `.verified` file. Both PVCs use the same NFS service;
this protects against logical mistakes, and off-site NFS/VM backups remain necessary
to recover from loss of that service. The 20Gi capacity is a request, not an NFS
quota; monitor actual backup growth and resize through GitOps before it fills.

For recovery, keep the public route off and API replicas zero in GitOps. Verify the
selected dump checksum and marker, then restore into a fresh isolated database and
compare counts before importing into the retained production database. Never run
`pg_restore --clean` against the active database as a diagnostic. The same reviewed
bootstrap process activates the recovered data. Image rollback changes only the
digest in values; it does not roll back schema or data.

NetworkPolicies allow only the existing Traefik pods into the API, only the API and
backup pods into PostgreSQL, and DNS egress. The API trusts forwarded headers only
from the cluster pod CIDR behind that restricted Gateway ingress; it has no general
internet egress or Kubernetes API token. PostgreSQL and backup run as UID 70; API
runs as UID 10001. All use read-only root filesystems and dropped capabilities.
