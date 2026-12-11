# Expenses production

Public origin: `https://expenses.api-api-api.com`. Argo Application: `apps-expenses`,
namespace `apps`. FastAPI backend of the «Траты» Android app: Google sign-in,
card and cash expenses, NBU exchange rates. Source repository:
`https://github.com/anomaly51/expenses` (private), policy `prod-only`.

The bootstrap follows `apps/notes-portal/README.md`: Vault policies and roles,
`kv/apps/expenses/env`, chart commit plus a second commit pinning `_release.revision`,
`EXPENSES_DEPLOY_ENABLED=true` in the source repository, then `replicas: 1`, data
import, and finally `routes.enabled: true` with `backup.suspend: false`.

## Vault

```sh
vault policy write expenses apps/expenses/runtime-policy.hcl
vault write auth/kubernetes/role/expenses @apps/expenses/runtime-role.json
vault policy write gitops-expenses apps/expenses/ci-policy.hcl
vault write auth/github/role/gitops-expenses @apps/expenses/ci-role.json
```

`kv/apps/expenses/env`, written through stdin with logging disabled:

| Key | Consumer / format |
| --- | --- |
| `POSTGRES_PASSWORD` | Dedicated PostgreSQL administrator; never exposed to API |
| `DATABASE_PASSWORD` | Non-superuser `expenses` role; also the dump reader |
| `DATABASE_URL` | `postgresql://expenses:<URL-encoded DATABASE_PASSWORD>@expenses-postgres:5432/expenses` |
| `OPENAI_API_KEY` | Optional; enables cloud voice transcription |
| `CLAUDE_CODE_OAUTH_TOKEN` | Optional; the owner's Claude subscription token (`claude setup-token`) for the in-app assistant |
| `EXPENSES_MCP_TOKEN` | Optional; bearer token for Claude Code's MCP endpoint `/mcp` (at least 32 characters) |
| `EXPENSES_MCP_EMAIL` | Optional; email of the app account that `/mcp` opens |

`GOOGLE_CLIENT_ID` is the public web client ID and lives in values. The API reaches
only PostgreSQL and public HTTPS (Google token keys, `bank.gov.ua` rates, OpenAI).

## Backups

Same verified dump as Notes: 02:37 Europe/Kyiv, restored into an isolated PostgreSQL
before it is kept, 30 days retention, `nfs-csi` PVCs with `Delete=false,Prune=false`.
