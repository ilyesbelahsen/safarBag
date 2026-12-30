FROM node:22-bookworm-slim AS base

WORKDIR /app
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates openssl \
    && rm -rf /var/lib/apt/lists/*

COPY apps/api/package.json apps/api/package-lock.json ./
COPY apps/api/prisma ./prisma

FROM base AS build
RUN npm ci
COPY apps/api ./
RUN npx prisma generate && npm run build

FROM base AS migrator
RUN npm ci
COPY apps/api/prisma ./prisma
CMD ["npm", "run", "prisma:migrate:deploy"]

FROM base AS production-dependencies
ENV PRISMA_SKIP_POSTINSTALL_GENERATE=true
RUN npm ci --omit=dev
COPY --from=build /app/node_modules/.prisma ./node_modules/.prisma

FROM base AS runner
ENV NODE_ENV=production PORT=3000
COPY --from=production-dependencies --chown=node:node /app/node_modules ./node_modules
COPY --from=build --chown=node:node /app/dist ./dist
USER node
EXPOSE 3000
CMD ["node", "dist/main.js"]
