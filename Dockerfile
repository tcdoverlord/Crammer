FROM node:24-bookworm-slim

WORKDIR /app

RUN apt-get update && apt-get install -y --no-install-recommends \
    python3 make g++ ca-certificates \
    && rm -rf /var/lib/apt/lists/*

RUN npm install --global pnpm@10.11.1

COPY . .

RUN pnpm install --frozen-lockfile

ARG NEXT_PUBLIC_MEDUSA_BACKEND_URL
ARG NEXT_PUBLIC_MEDUSA_PUBLISHABLE_KEY
ARG NEXT_PUBLIC_BASE_URL
ARG NEXT_PUBLIC_DEFAULT_REGION=us
ARG NEXT_PUBLIC_STRIPE_KEY
ARG APP=backend

RUN case "$APP" in \
    storefront) pnpm --filter @dtc/storefront build ;; \
    backend) pnpm --filter @dtc/backend build ;; \
    *) exit 1 ;; \
    esac

ENV NODE_ENV=production
ENV APP=$APP

CMD ["sh", "-c", "if [ \"$APP\" = storefront ]; then exec pnpm --filter @dtc/storefront exec next start --hostname 0.0.0.0 --port ${PORT:-8000}; else cd /app/apps/backend/.medusa/server && exec /app/apps/backend/node_modules/.bin/medusa start; fi"]
