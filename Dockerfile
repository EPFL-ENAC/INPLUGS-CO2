# Build stage
FROM node:22-alpine AS builder

WORKDIR /app

# Copy package files for dependency installation
COPY package.json package-lock.json ./

# Install dependencies
RUN npm ci --ignore-scripts

# Copy source code
COPY . .

# Build the application (creates ./dist)
RUN npm run build

# Production stage
# nginx as uid 101 on port 8080. The digest pins the content of the tag.
FROM nginx/nginx-unprivileged:stable-alpine-slim@sha256:2f4941bde3c236817a85477f838e0a327cca4f221a20d01bcd49d5b34153636f
# The alpine base lags the package repository of Alpine: take every fixed package.
USER root
RUN apk upgrade --no-cache && rm -f /etc/nginx/conf.d/default.conf
USER 101

COPY nginx/nginx.conf                  /etc/nginx/nginx.conf
COPY nginx/site-prod.conf              /etc/nginx/conf.d/site-prod.conf

# Copy built static files from build stage
COPY --from=builder /app/dist/ /usr/share/nginx/html

EXPOSE 8080

# # Create app directory for entrypoint to dynamically inject env variables
# COPY entrypoint.sh /usr/share/nginx/html/entrypoint.sh
# ENTRYPOINT ["/usr/share/nginx/html/entrypoint.sh"]

# Start nginx in foreground
CMD ["nginx", "-g", "daemon off;"]

HEALTHCHECK --interval=30s --timeout=3s CMD wget -qO- http://127.0.0.1:8080/health || exit 1
