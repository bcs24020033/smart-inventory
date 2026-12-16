# Smart Inventory Backend — Production Container Image
# Uses Node.js 24 LTS Alpine (includes built-in node:sqlite without native C++ build toolchains)
FROM node:24-alpine AS runtime

WORKDIR /app

# Create non-root runtime user and persistent data/uploads directories
RUN addgroup -S appgroup && adduser -S appuser -G appgroup \
    && mkdir -p /data /uploads \
    && chown -R appuser:appgroup /app /data /uploads

COPY package.json package-lock.json* ./
RUN npm ci --omit=dev && npm cache clean --force

COPY src ./src

ENV NODE_ENV=production \
    HOST=0.0.0.0 \
    PORT=4000 \
    DB_PATH=/data/smart_inventory.db \
    UPLOAD_DIR=/uploads

EXPOSE 4000

USER appuser

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD node -e "fetch('http://127.0.0.1:' + (process.env.PORT || 4000) + '/api/v1/health').then(r => process.exit(r.ok ? 0 : 1)).catch(() => process.exit(1))"

CMD ["node", "src/server.js"]
