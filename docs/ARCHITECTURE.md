# Crammer professional target

Authority: https://github.com/tcdoverlord/TCD-Medusa-Pro-Blueprint

The full target remains 14 components. This alpha uses Node applications on the Windows host, with Dockerized PostgreSQL and Redis. It is **not** the all-container deployment topology yet. Validate the starter first; then containerize backend/worker from the same image, storefront separately. Staging before Railway production.

| Component | Foundation code / next gate |
|---|---|
| Crammer storefront | Branded original Next.js routes, checkout, accounts; test catalog and cart |
| Backend / Admin | Official Medusa 2.23.1, Crammer store seed; Medusa admin identity retained; custom branding later |
| PostgreSQL | Compose service, health check, named volume; migration and restore test required |
| Redis | Compose service and event/workflow/caching/locking config; runtime proof required |
| Dedicated worker | Worker mode config accepts server/worker/shared; alpha starts shared only; split and verify later |
| Object storage | Pending S3-compatible service and provider, bucket init, private access and catalog URLs |
| Media proxy | Pending allowlisted source, private object access, resizing/cache, SSRF prevention |
| Meilisearch | Pending provider for Medusa 2.23.1 Search Module; preserve native product definition and adapter, prove filtering/reindex |
| Stripe | Pending sandbox provider and webhook integration; upstream Stripe UI is not a configured gateway |
| Google OAuth | Pending auth provider and callbacks, shared cache validation |
| Resend | Pending notification provider, test recipients and verified sender |
| Shippo | Pending fulfillment provider, sandbox rates and labels |
| Analytics | Pending consent-aware event tracking; no live identifiers |
| Search Console | Pending ownership verification and sitemap submission; local crawling disabled |

The existing TCD Medusa Control Center will be connected after local service identities and health checks are proven. It must use Crammer's unique ports and Compose project; do not point its repair actions at production.

## Upstream evidence and version lock

- Uploaded archive comment: `2e5004fbb3e053869566f093532aac65a6797fbc` (recorded from ZIP; not independently checked against remote Git).
- Medusa 2.23.1, Next.js 16.3.8, pnpm 10.11.1, Node >=22.23.4 (manifest requirements).
- PostgreSQL 16.13-alpine and Redis 7.4.8-alpine selected for isolated development; record pulled image digests after boot.
- Preserve MIT license and upstream README. Keep workspace package names intact and freeze lockfile. The existing locked @medusajs/caching-redis 2.23.1 snapshot is added as a direct backend dependency; no dependency upgrades.
- Medusa's older Meilisearch integration guide is deprecated in 2.21.1+; use Search Module provider API rather than introducing a second storefront search path without review.

References:
- https://github.com/medusajs/dtc-starter
- https://docs.medusajs.com/learn/production/worker-mode
- https://docs.medusajs.com/resources/infrastructure-modules/event/redis
- https://docs.medusajs.com/resources/infrastructure-modules/workflow-engine/redis
- https://docs.medusajs.com/resources/infrastructure-modules/caching/providers/redis
- https://docs.medusajs.com/resources/infrastructure-modules/locking/redis
- https://docs.medusajs.com/resources/infrastructure-modules/file/s3
- https://docs.medusajs.com/resources/infrastructure-modules/search/providers
- https://docs.medusajs.com/resources/integrations/guides/meilisearch
- https://docs.medusajs.com/resources/medusa-cli/commands/develop

## Build order
1. Local environment, frozen install, migration, admin, storefront, test order.
2. Containerize application processes, isolate worker, test Redis-backed queue execution.
3. Object storage and media proxy, upload and image delivery tests.
4. Meilisearch provider, indexing and query parity tests.
5. Add all six integrations in test mode (Search Console only on staging/production with permission).
6. Control Center integration and backups, restore and end-to-end tests.
7. Railway staging, deployment/rollback rehearsal, production approval.
