# Smart Inventory Architecture A Backend — Production Container Image
# Supports both User Backend (`node src/server.js`, port 4000) and
# Independent Admin Backend (`node src/adminServer.js`, port 4001) on Supabase PostgreSQL 17.
FROM node:24-alpine AS runtime

WORKDIR /app

# Create non-root runtime user and local storage directories
RUN addgroup -S appgroup && adduser -S appuser -G appgroup \
    && mkdir -p /data /uploads \
    && chown -R appuser:appgroup /app /data /uploads

COPY package.json package-lock.json* ./
RUN npm ci --omit=dev && npm cache clean --force

COPY src ./src
COPY supabase ./supabase

ENV NODE_ENV=production \
    HOST=0.0.0.0 \
    PORT=4000 \
    DB_DRIVER=postgres \
    SUPABASE_DB_SSL=require \
    PG_POOL_MAX=5 \
    UPLOAD_DIR=/uploads

EXPOSE 4000 4001

USER appuser

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD node -e "fetch('http://127.0.0.1:' + (process.env.PORT || 4000) + '/api/v1/health').then(r => process.exit(r.ok ? 0 : 1)).catch(() => process.exit(1))"

CMD ["node", "src/server.js"]
