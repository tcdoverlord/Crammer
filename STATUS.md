# Crammer upgrade staging — beta.2 candidate

Changes copied from FuzzyGloves are proposed improvements, not independently verified Crammer features.

- [x] Create isolated Git worktree; leave existing Crammer `main` unchanged.
- [x] Stage product gallery lightbox, cart repair, Dockerfile, S3 media proxy, and portable OAuth routes.
- [ ] Audit diff for branding, credentials, local-only assumptions, dependencies and security.
- [ ] Build backend and storefront with clean environment settings.
- [ ] Validate separate local runtime: product, cart, login and checkout regression.
- [ ] Verify S3 proxy and deployment configuration.
- [ ] Review and push a PR; only tag after tests pass.
- [ ] Dedicated worker, Meilisearch, and live payments remain outside this candidate.

---
# Crammer progress — 0.1.0 Foundation Alpha

Blueprint: https://github.com/tcdoverlord/TCD-Medusa-Pro-Blueprint

- [x] Inspect uploaded DTC starter and capture exact versions.
- [x] Add Crammer storefront identity, local infrastructure configuration and Windows bootstrap.
- [x] Install pinned dependencies on Windows.
- [x] Verify Docker PostgreSQL and Redis health and application connectivity.
- [x] Run Medusa migration and initial data seed successfully.
- [x] Create local admin.
- [x] Backend HTTP health endpoint returned 200 OK.
- [ ] Verify admin sign-in, local publishable key and storefront.
- [ ] Verify storefront, native search, cart and synthetic test order.
- [ ] Full app Docker images / separated server and worker.
- [ ] S3-compatible object storage and media proxy.
- [ ] Meilisearch provider and indexing.
- [ ] Stripe, Google OAuth, Resend, Shippo, analytics and Search Console.
- [ ] Control Center, backups and recovery drill.
- [ ] Railway staging, approval and production.

Runtime evidence (developer Windows session, 2026-11-30): Node 24.19.0; pnpm 10.11.1; 1,545 packages installed; PostgreSQL and Redis healthy; Redis cache, event bus, locking and workflow connections established; migrations, links, native search index creation and initial data seed completed; admin created; backend HTTP 200 OK. pnpm reported five ignored dependency build scripts; leave policy unchanged until reviewed. Storefront runtime and production builds are not yet verified by supplied logs. Fresh-clone replay and new setup launcher are untested. No production deployment or credentials used in this checkpoint.

Record test commands, commit, evidence and errors here after local runs. Keep passwords and secret keys out of the record.
