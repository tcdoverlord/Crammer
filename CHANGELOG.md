# Changelog

## 1.0.0-beta.2 candidate — FuzzyGloves-to-Crammer portability
- Stage production-proven product gallery lightbox from the FuzzyGloves development branch.
- Stage cart cookie awaiting / checkout race repair.
- Stage production multi-app Dockerfile and Docker build exclusions.
- Stage reusable S3 media proxy as an optional standalone service.
- Remove hard-coded local hostnames from Google customer login routes using environment configuration.
- Deployment support, Docker integration, media configuration, provider wiring and full tests are still pending.
- This candidate must not be advertised as a verified production release.
## 0.1.0 — Foundation Alpha
- Start from the user-supplied official Medusa DTC Starter snapshot.
- Preserve resolved dependency versions, workspace identifiers and MIT license; add a direct backend reference to the existing locked Redis caching provider.
- Crammer storefront branding, favicon, social images and new-store name.
- Local Docker PostgreSQL and Redis with random credentials and loopback ports.
- Redis event/workflow/caching/locking and worker-mode configuration, pending runtime verification.
- PowerShell setup and safety checks, full 14-component architecture, status tracker.
- Limit upstream update workflow to manual dispatch for now.
- No production deployment; external providers and isolated worker not yet implemented/verified.

### Windows checkpoint (2026-11-30)
- Record successful dependency install, infrastructure health, migration, seed, admin creation and backend health.
- Add first-time Windows setup launcher; clean-clone replay remains pending.
- No changes to runtime dependencies or commerce engine.
