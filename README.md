# Crammer — Professional Commerce Foundation

**Build the foundation once. Launch independent commerce brands.**

Developed by [Talented Creative Design](https://talentedcreativedesign.com/).

[![Explore Crammer](https://img.shields.io/badge/Explore-Interactive%20Website-059669?style=for-the-badge)](https://tcdoverlord.github.io/Crammer/)
[![Beta 2](https://img.shields.io/badge/Release-v1.0.0--beta.2-blue?style=for-the-badge)](https://github.com/tcdoverlord/Crammer/releases/tag/v1.0.0-beta.2)

## Explore the interactive website

**[https://tcdoverlord.github.io/Crammer/](https://tcdoverlord.github.io/Crammer/)**

Explore the architecture, configure a sample business identity, select regional settings and infrastructure ports, and preview or export a configuration plan. The browser-based demonstration does not provision infrastructure or deploy a store.

## What is Crammer?

Crammer is a reusable headless commerce foundation designed for independent businesses, developers and agencies that want to avoid rebuilding the same commerce infrastructure for every storefront.

It brings together a Medusa commerce backend, Next.js storefront, administrative tools, containerized infrastructure and experimental Windows automation in a single project.

## Beta 2 — December 3, 2026

| Capability | Description |
| --- | --- |
| Commerce backend | Medusa v2 product, customer, inventory and order management |
| Storefront | Next.js regional storefront and product galleries |
| Independent infrastructure | Configurable PostgreSQL and Redis instances |
| Store builder | Experimental PowerShell planning and creation tools |
| Admin setup | Interactive administrator configuration and email/password authentication |
| Inventory import | CSV-based stock updates by SKU and location |
| Media | S3-compatible media proxy and 10 MB admin upload configuration |
| Product presentation | Expanded image gallery and lightbox |
| Integrations | Optional Google authentication, Stripe, object storage and test shipping configuration |
| Deployment | Docker build foundation and configurable environment settings |

## Architecture

```mermaid
flowchart TD
    Customer --> Storefront[Next.js storefront]
    Storefront --> Backend[Medusa commerce backend]
    Admin[Commerce administrator] --> Backend
    Backend --> DB[(PostgreSQL)]
    Backend --> Redis[(Redis)]
    Backend --> Storage[Optional object storage]
    Storefront --> Media[Media proxy]
    Media --> Storage
    Backend -. optional .-> Integrations[Payment / authentication / shipping]
```

## Commercial implementation

[FuzzyGloves.com](https://fuzzygloves.com/) is a commercial storefront developed using the Crammer foundation. It demonstrates the project's direction: a shared technical foundation with independent branding, catalog, inventory and deployment configuration.

## Getting started

Development prerequisites: Git, Node.js, pnpm, Docker and Windows PowerShell for the included builder scripts. The Beta 2 development environment used Node.js 24 and pnpm 10.11.1.

```powershell
git clone https://github.com/tcdoverlord/Crammer.git
cd Crammer
git checkout v1.0.0-beta.2
```

Read the [Windows setup documentation](docs/LOCAL-WINDOWS.md) before starting services. Review the experimental scripts and their path defaults before executing them on a new machine.

| Builder script | Purpose |
| --- | --- |
| `scripts/builder/New-CrammerStore.ps1` | Business configuration and store creation planning |
| `scripts/builder/New-CrammerInfrastructure.ps1` | Independent local infrastructure configuration |
| `scripts/builder/Setup-CrammerSecure-v0.2.ps1` | Experimental administrator setup |
| `scripts/builder/Start-CrammerServer-v0.2.ps1` | Configurable backend and storefront launch workflow |

Keep environment files, credentials, database backups and integration secrets outside version control. Use isolated development infrastructure and sandbox integrations while evaluating the release.

## Repository layout

```text
Crammer/
├── apps/backend/       # Medusa commerce backend and admin
├── apps/storefront/    # Next.js storefront
├── services/media-proxy/
├── scripts/builder/    # Experimental Windows automation
├── docs/               # Documentation and interactive website
├── Dockerfile
├── compose.local.yml
├── CHANGELOG.md
└── STATUS.md
```

## Release status

**Beta 2 is a developer prerelease, not a production-certified turnkey installer.**

Development validation included backend/admin and storefront builds, isolated PostgreSQL and Redis startup, database migrations, sample catalog seeding and local admin login. The media proxy health endpoint was also exercised. Some builds preceded the final authentication adjustment.

Remaining work includes full storefront runtime validation on the new infrastructure, builder portability, inventory import runtime testing, real object-storage validation, end-to-end payment and optional integration testing, and deployment-specific security hardening. The preliminary credential review is not a comprehensive security audit.

See [STATUS.md](STATUS.md) and [CHANGELOG.md](CHANGELOG.md) for additional project details.

## Project links

- [Interactive Crammer website](https://tcdoverlord.github.io/Crammer/)
- [GitHub repository](https://github.com/tcdoverlord/Crammer)
- [Download Beta 2](https://github.com/tcdoverlord/Crammer/releases/tag/v1.0.0-beta.2)
- [Report an issue](https://github.com/tcdoverlord/Crammer/issues)
- [Talented Creative Design](https://talentedcreativedesign.com/)
- [FuzzyGloves.com](https://fuzzygloves.com/)

---

**Crammer | Talented Creative Design**

A reusable foundation for independent commerce.
