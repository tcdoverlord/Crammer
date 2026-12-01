# Windows first boot — Crammer 0.1.0

This foundation is deliberately local-only. Do not reuse Railway variables, production dumps, live payment keys or a FuzzyGloves database tunnel. Keep Docker Desktop using Linux containers and open a fresh PowerShell session. Ports are intentionally different from the existing store.

| Service | Address |
|---|---|
| PostgreSQL | 127.0.0.1:55432, database `crammer_dev` |
| Redis | 127.0.0.1:56379 |
| Admin | http://127.0.0.1:19000/app |
| Store API | http://127.0.0.1:19000 |
| Storefront | http://127.0.0.1:18000 |

## 1. Prerequisites

```powershell
cd D:\GitHub\Crammer
node --version
npm --version
npm install -g pnpm@10.11.1
pnpm --version
docker --version
docker compose version
docker info --format '{{.ServerVersion}}'
```

Node >=22.23.4 and pnpm 10.11.1 are required. Docker Compose must support `up --wait` (current Docker Desktop does). If an npm or Docker command fails, resolve it before continuing. The script checks the local Windows Docker context; it does not stop unrelated services.

## 2. Generate local secrets and start infrastructure

Run each command separately. Inspect the script before using a process-only execution-policy bypass. No system policy is changed.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Local.ps1 -Action Prepare
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Local.ps1 -Action Infra
```

`Prepare` generates four random secrets in `.env.crammer.local` and creates the two app environment files without overwriting existing files. Keep the secret file with the local database volume; losing it can prevent reconnecting. Never commit it. Docker container inspection can reveal local credentials to users with Docker access. Do not share unredacted inspection output.

## 3. Install exact dependencies and migrate

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Local.ps1 -Action Install
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Local.ps1 -Action Migrate
```

The lockfile is used with `--frozen-lockfile`. Its only dependency change is promoting the already-locked `@medusajs/caching-redis` 2.23.1 provider to a direct backend dependency for pnpm resolution. The migration includes the starter's initial data; Crammer is the default store name for a fresh database. The starter seeds a European region, so the foundation uses `dk`; a US region and USD default are a subsequent explicit change, not a hidden modification. Do not manually repeat the initial seed. If pnpm reports ignored dependency build scripts, review the named packages and their installed documentation; do not blanket-approve unknown scripts. On failure stop and save the sanitized error; do not reset volumes.

## 4. Create the local administrator

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Local.ps1 -Action Admin
```

Use a unique local email and a unique password of 12–128 letters, digits, periods, underscores or hyphens (restricted for safe Windows CLI handling). Input is hidden and not written to the script or shell history; the upstream CLI accepts the password as a process argument, which can be visible to privileged local process inspection. Never reuse a production password. If you already created the account, skip this step.

## 5. Start backend / Admin (terminal 1)

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Local.ps1 -Action Backend
```

Leave this terminal open. After startup, check `http://127.0.0.1:19000/health`, then open `http://127.0.0.1:19000/app`. Sign in and locate Settings → Publishable API Keys. Select the initial publishable key (or create one), verify it is linked to the default sales channel, and copy the `pk_` value. Do not use an admin secret API key.

## 6. Connect storefront (terminal 2)

Open a new PowerShell window, go to the same folder and run:

```powershell
cd D:\GitHub\Crammer
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Local.ps1 -Action ConfigureStorefront
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Local.ps1 -Action Storefront
```

Paste the local publishable key when prompted, then open http://127.0.0.1:18000. The script checks the key and that the backend returns regions. Use `/dk/store` to check the catalog. If no demo products show, inspect the admin catalog; optional upstream demo script is `apps/backend/src/scripts/seed-demo-products.ts` and must be reviewed for idempotency before running. The base includes Medusa's native search; Meilisearch is not wired yet.

## 7. Verify and stop

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Local.ps1 -Action Status
```

Record healthy containers, successful migration, admin sign-in, region/API result, storefront load, and an order with test/manual payment in `STATUS.md`. Ctrl+C in the two application terminals to stop the Node processes. To stop the database and Redis without deleting data:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Local.ps1 -Action StopInfra
```

Restart using `Infra`, `Backend`, `Storefront` in the same sequence. Do not run `docker compose down -v` as a repair shortcut. Do not expose development ports publicly or set up tunnels. Placeholder store policies and sample shipping/returns metadata must be replaced before any real storefront launch. The guard prevents obvious cross-project URL mistakes but is not a security sandbox; inspect all scripts and environment settings.

## Problems to report

- `pnpm` missing: install the pinned version; reopen PowerShell if PATH was stale.
- Port in use: check the listening process, do not terminate FuzzyGloves or other projects. The ports are part of this alpha's fixed local contract.
- Database auth failure: check that the original generated secret file matches the existing Crammer volume; don't delete data or recreate credentials blindly.
- Redis startup error: inspect `docker compose` logs for this project only, redact credentials, and compare the installed Medusa module documentation to the configuration.
- Migration failure: keep the full error and stop; don't manually seed or start the storefront until fixed.
- Missing publishable key: confirm the key is local, publishable and linked to the sales channel.
- Build errors: do not silently upgrade the lockfile or disable lint. Report the package, command and error.
