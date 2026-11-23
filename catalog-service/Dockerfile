FROM node:26-alpine AS builder

WORKDIR /app

COPY package*.json ./
RUN npm ci --omit=dev && npm cache clean --force

COPY src ./src

FROM gcr.io/distroless/nodejs26-debian13:nonroot

WORKDIR /app

COPY --from=builder --chown=nonroot:nonroot /app/node_modules ./node_modules
COPY --from=builder --chown=nonroot:nonroot /app/src ./src

ENV NODE_ENV=production
ENV PORT=3000

USER nonroot

HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 \
     CMD ["/nodejs/bin/node", "-e", "require('http').get('http://127.0.0.1:3000/health', r => process.exit(r.statusCode === 200 ? 0 : 1)).on('error', () => process.exit(1))"]
CMD ["src/index.js"]
