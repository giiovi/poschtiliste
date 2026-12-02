# syntax=docker/dockerfile:1

FROM node:24-trixie-slim AS build

WORKDIR /app

COPY package.json package-lock.json ./
COPY backend/package.json backend/package.json
COPY frontend/package.json frontend/package.json
RUN npm ci

COPY backend backend
COPY frontend frontend
RUN npm run build

# keeps the dev dependencies and the tests, the ci pipeline runs the tests in containers of this stage
FROM build AS test

ENV CI=true

FROM build AS production-dependencies

RUN npm prune --omit=dev

FROM node:24-trixie-slim AS runtime

# links the published image to the repository in the github container registry
LABEL org.opencontainers.image.source=https://github.com/giiovi/poschtiliste

ENV NODE_ENV=production \
    PORT=3000 \
    DATABASE_CLIENT=sqlite3 \
    DATABASE_FILENAME=/data/poschtiliste.sqlite \
    FRONTEND_DIST_DIR=/app/frontend/dist

WORKDIR /app

COPY --from=production-dependencies --chown=node:node /app/node_modules ./node_modules
COPY --from=build --chown=node:node /app/backend/package.json ./backend/package.json
COPY --from=build --chown=node:node /app/backend/dist ./backend/dist
COPY --from=build --chown=node:node /app/frontend/dist ./frontend/dist

RUN mkdir -p /data && chown node:node /data

USER node

EXPOSE 3000
VOLUME ["/data"]

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD node -e "fetch('http://127.0.0.1:' + (process.env.PORT || '3000') + '/api/health').then(response => { if (!response.ok) process.exit(1) }).catch(() => process.exit(1))"

CMD ["sh", "-c", "node backend/dist/src/db/migrate.js && exec node backend/dist/src/server.js"]
