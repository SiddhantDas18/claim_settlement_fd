# Frontend image: builds the Vite app and serves it with `vite preview` on :5173.
# The preview server reuses the /api and /health proxy from vite.config.ts (backend address = BACKEND_URL),
# so the browser stays on one origin (no CORS setup needed).
# Note: `vite preview` is fine for learning/local use; swap in nginx for real production later.
# Build: docker build -t claim-settlement-frontend .
FROM node:22-alpine
WORKDIR /app
# Run everything as the non-root `node` user, and let it own /app: at startup Vite writes a compiled
# copy of vite.config.ts into node_modules/.vite-temp, which fails (crash loop) if root owns node_modules.
RUN chown node:node /app
USER node

COPY --chown=node:node package.json package-lock.json ./
RUN npm ci

COPY --chown=node:node . .
# Baked into the JS bundle at build time. Empty = same origin, i.e. calls go through the preview server's proxy.
ARG VITE_API_URL=
ENV VITE_API_URL=${VITE_API_URL}
RUN npm run build

# Read by vite.config.ts when the server starts.
ENV BACKEND_URL=http://host.docker.internal:8000
EXPOSE 5173
HEALTHCHECK --interval=15s --timeout=3s --start-period=10s --retries=3 \
    CMD wget -q -O /dev/null http://127.0.0.1:5173/ || exit 1
CMD ["npx", "vite", "preview", "--host", "0.0.0.0", "--port", "5173", "--strictPort"]
