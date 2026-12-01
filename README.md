<p align="center"><img src="branding/crammer.svg" width="110" alt="Crammer logo"></p>
<h1 align="center">Crammer — Professional Headless Commerce</h1>
<p align="center">Talented Creative Design · Powered by Medusa · v0.1.0 Foundation Alpha — Windows checkpoint</p>

Crammer is a reusable commerce distribution built from the official Medusa DTC Starter, not a replacement for the Medusa engine. The first alpha focuses on a reproducible isolated local foundation and storefront identity. It retains the original storefront checkout, catalog, accounts, native search, APIs, workflows and admin functionality.

**Development prerelease, not production-ready.** On November 30, 2026, the developer verified dependency installation, healthy Docker PostgreSQL/Redis, database migrations and seeding, local administrator creation, and backend `/health` returning `200 OK` on Windows. Admin sign-in, publishable key and storefront completion, production builds, clean-clone reproduction and the remaining architecture services are not yet evidenced. See [STATUS.md](STATUS.md).

- [Start here: Windows step-by-step local setup](docs/LOCAL-WINDOWS.md)
- [All 14 components and technical roadmap](docs/ARCHITECTURE.md)
- [Development and verification tracker](STATUS.md)
- [Original upstream README](UPSTREAM-README.md)
- [AI development instructions](AGENTS.md)
- [Master TCD Medusa Pro Blueprint](https://github.com/tcdoverlord/TCD-Medusa-Pro-Blueprint)

## Version baseline

Medusa 2.23.1 · Next.js 16.3.8 · Node >=22.23.4 · pnpm 10.11.1 · PostgreSQL 16.13-alpine · Redis 7.4.8-alpine (development image tags). All original resolved versions preserved; the lockfile adds a direct backend reference to the existing @medusajs/caching-redis 2.23.1 snapshot. Package IDs `@dtc/backend` and `@dtc/storefront` retained to avoid breaking dependency and workspace references.

## Fresh local setup (Windows PowerShell)

Install Node.js >=22.23.4 (Node 24 recommended), Git, and Docker Desktop with Linux containers. Start Docker Desktop. From a fresh checkout:

```powershell
git clone https://github.com/tcdoverlord/Crammer.git
cd Crammer
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Setup-Local.ps1
```

Review the scripts before running. The setup launcher installs the pinned pnpm version if absent, prepares unique local secrets, starts infrastructure, installs all locked dependencies, migrates and prompts for an admin account. It is for fresh checkouts only; if interrupted after initialization, resume with the individual actions in the [Windows guide](docs/LOCAL-WINDOWS.md). On the same PC, existing Crammer volumes and fixed ports must be handled explicitly; do not delete volumes to start a second clone. No production credentials are needed.

Start the backend in terminal 1:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Local.ps1 -Action Backend
```

Check http://127.0.0.1:19000/health and sign in at http://127.0.0.1:19000/app. In Settings → Publishable API Keys, create or select a local key linked to the default sales channel. Then in terminal 2, from the same checkout:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Local.ps1 -Action ConfigureStorefront
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Local.ps1 -Action Storefront
```

Visit http://127.0.0.1:18000. Storefront and backend build commands are defined in the workspace manifests (`pnpm --filter @dtc/backend build`, `pnpm --filter @dtc/storefront build`). Production builds are a separate, still-unverified checkpoint; do not treat a successful dev server as a production build. See the Windows guide for prerequisites, restart and diagnostics.

The repository contains the source, workspace manifests, lockfile and setup scripts, not `node_modules`, database volumes, private environment files or generated build caches. A new install downloads dependencies and Docker images; internet access is required. Retain the pinned lockfile and never commit local credentials.

## Attribution and license

Derived from [Medusa DTC Starter](https://github.com/medusajs/dtc-starter), archive revision recorded in [architecture](docs/ARCHITECTURE.md). The original [MIT license](LICENSE) and attribution are preserved. Medusa and Next.js remain credited. Crammer branding and local orchestration are Talented Creative Design customizations.
