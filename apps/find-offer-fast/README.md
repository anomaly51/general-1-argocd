# Find Offer Fast mobile API

Native Android backend: FastAPI/Python 3.12, PostgreSQL 17 and Redis 7.4.

- API: https://fof-api.api-api-api.com
- Demo: https://fof-demo.api-api-api.com — a separate API process and database (`fof_demo`) with invented people; sign-in by persona. The database is made anew at a restart once it is a week old.
- Source: https://github.com/anomaly51/find-offer-fast-backend
- Google Cloud: fof-mobile-20261130 (catprogrammer.vlad@gmail.com)
- Vault: kv/apps/find-offer-fast/env, synchronized by VSO.
- Two API replicas; rolling updates; readiness checks PostgreSQL and Redis.
- Alembic init containers use a PostgreSQL advisory lock.
- New database PVC: find-offer-fast-mobile-postgres.
- Previous PostgreSQL PVC find-offer-fast-postgres is retained for recovery.
- Photo PVC retained, shared by both API replicas.
- Redis contains expiring nonces, rate counters and 15-second private list caches.
- PostgreSQL is the authority for sessions, roles, reports and payouts.
- Old worker and RabbitMQ application bindings are removed. FCM is disabled pending its setup.

Chart revisions are pinned to full Git commits. CI only updates immutable image digests.
