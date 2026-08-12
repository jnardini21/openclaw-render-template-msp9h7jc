FROM node:22.22.3-slim

RUN apt-get update && apt-get install -y git curl procps python3 make g++ cron tini && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY package.json ./
RUN npm install --omit=dev --prefer-online && npm cache clean --force

# gbrain's bin is a `#!/usr/bin/env bun` TypeScript entrypoint and its package.json
# declares engines.bun >=1.3.10, so Node cannot execute it. Bun is a runtime
# dependency here, not just a build tool.
#
# Copied from the official image rather than installed via bun.sh/install: that
# script resolves a CPU-specific artifact at runtime and fails to fetch one on
# emulated amd64 builders.
ENV BUN_INSTALL=/usr/local/bun
ENV PATH="$BUN_INSTALL/bin:$PATH"
COPY --from=oven/bun:1.3.14-slim /usr/local/bin/bun /usr/local/bin/bun
RUN bun install -g github:garrytan/gbrain && gbrain --version

ENV PATH="/app/node_modules/.bin:$PATH"
ENV ALPHACLAW_ROOT_DIR=/data
# configDir() resolves to $GBRAIN_HOME/.gbrain, so this keeps gbrain's config and
# state on the mounted disk instead of a container-local home that resets on deploy.
ENV GBRAIN_HOME=/data

RUN mkdir -p /data

EXPOSE 3000

ENTRYPOINT ["/usr/bin/tini", "--"]
CMD ["alphaclaw", "start"]
