# Multi-Stage-Build für Google Cloud Run.
# PostgreSQL und Fotos liegen bei Supabase; dieses Image enthält nur die API.

FROM node:24-alpine AS build
WORKDIR /app

# Nur Manifeste zuerst kopieren, damit `npm ci` als Layer gecacht wird.
COPY package.json package-lock.json ./
RUN npm ci

COPY tsconfig.json ./
COPY src ./src
RUN npm run build

FROM node:24-alpine AS runtime
WORKDIR /app

ENV NODE_ENV=production

# Produktionsabhängigkeiten (inkl. node-pg-migrate für den Migrations-Job).
COPY package.json package-lock.json ./
RUN npm ci --omit=dev && npm cache clean --force

COPY --from=build /app/dist ./dist
COPY migrations ./migrations

# Cloud Run führt Container als Nicht-Root aus.
USER node

# Cloud Run injiziert PORT (Standard 8080); env.ts liest process.env.PORT.
ENV PORT=8080
EXPOSE 8080

CMD ["node", "dist/server.js"]
