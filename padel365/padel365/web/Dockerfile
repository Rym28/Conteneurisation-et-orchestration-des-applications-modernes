# --- Étape 1 : construction du site statique ---
FROM node:22-alpine AS build
WORKDIR /src
COPY package*.json ./
# npm ci dès qu'un package-lock.json est versionné (build reproductible)
RUN if [ -f package-lock.json ]; then npm ci; else npm install; fi
COPY . .
RUN npm run build

# --- Étape 2 : service par Nginx, sans root (écoute sur 8080) ---
FROM nginxinc/nginx-unprivileged:1.28-alpine
ENV API_URL=http://api:8080
COPY nginx/default.conf.template /etc/nginx/templates/default.conf.template
COPY --from=build /src/dist /usr/share/nginx/html
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=3s CMD wget -qO- localhost:8080/healthz || exit 1
