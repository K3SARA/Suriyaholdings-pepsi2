FROM node:20-alpine AS web-builder

WORKDIR /app

COPY package.json package-lock.json ./
COPY packages/shared/package.json packages/shared/package.json
COPY apps/web/package.json apps/web/package.json

RUN npm install --workspace=packages/shared --workspace=apps/web --include-workspace-root

COPY packages/shared packages/shared
COPY apps/web apps/web

RUN npm run build -w apps/web

FROM node:20-alpine

WORKDIR /app

# Copy monorepo manifests first for dependency install layer caching
COPY package.json package-lock.json ./
COPY apps/server/package.json apps/server/package.json
COPY packages/shared/package.json packages/shared/package.json

# Install only server + shared workspace dependencies
RUN npm install --omit=dev --workspace=packages/shared --workspace=apps/server --include-workspace-root

# Copy backend runtime workspaces and built web assets
COPY apps/server apps/server
COPY packages/shared packages/shared
COPY --from=web-builder /app/apps/web/dist apps/web/dist

ENV NODE_ENV=production

WORKDIR /app/apps/server

CMD ["npm", "run", "start"]
