# Changelog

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
