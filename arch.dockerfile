# ╔═════════════════════════════════════════════════════╗
# ║                       SETUP                         ║
# ╚═════════════════════════════════════════════════════╝
# GLOBAL
  ARG APP_UID=1000 \
      APP_GID=1000 \
      APP_GO_VERSION=0

# APP
  ARG BUILD_NODE_VERSION=24 \
      BUILD_SRC=lukevella/rallly \
      BUILD_ROOT=/opt/rallly

# :: FOREIGN IMAGES
  FROM 11notes/util AS util
  FROM 11notes/distroless:node-stable AS distroless-node
  FROM 11notes/distroless:localhealth AS distroless-localhealth


# ╔═════════════════════════════════════════════════════╗
# ║                      SOURCE                         ║
# ╚═════════════════════════════════════════════════════╝
  FROM node:${BUILD_NODE_VERSION}-alpine AS source
  ARG BUILD_SRC \
      APP_VERSION
  COPY --from=util / /

  RUN set -ex; \
    eleven cve prepare;

  RUN set -ex; \
    eleven git clone https://github.com/${BUILD_SRC}.git v${APP_VERSION} /src;

  RUN set -ex; \
    eleven cve node /src;


# ╔═════════════════════════════════════════════════════╗
# ║                       BUILD                         ║
# ╚═════════════════════════════════════════════════════╝
# :: ENTRYPOINT
  FROM 11notes/go:${APP_GO_VERSION} AS entrypoint
  COPY ./build/go/entrypoint /go/entrypoint
  RUN set -ex; \
    cd /go/entrypoint; \
    eleven go build /entrypoint main.go; \
    eleven distroless /entrypoint;


# :: RALLLY
  FROM node:${BUILD_NODE_VERSION}-alpine AS build
  COPY --from=source /src /src
  COPY --from=util / /
  ARG APP_VERSION \
      BUILD_ROOT \
      BUILD_SRC \
      SELF_HOSTED=true

  ENV PNPM_HOME="/pnpm" \
      PATH="/pnpm/bin:${PATH}" \
      SKIP_ENV_VALIDATION=1 \
      NEXT_TELEMETRY_DISABLED=1 \
      NEXT_PUBLIC_APP_VERSION=${APP_VERSION} \
      NEXT_PUBLIC_SELF_HOSTED=${SELF_HOSTED}

  RUN set -ex; \
    eleven cve prepare;

  RUN set -ex; \
    apk --no-cache --update add \
      git \
      pnpm \
      libc6-compat \
      openssl \
      binutils; \
    pnpm install -g corepack; \
    corepack enable; \
    pnpm add -g turbo;

  COPY ./build/rallly/ /tmp/
  RUN set -ex; \
    cd /src; \
    git apply --verbose /tmp/s3.patch; \
    git apply --verbose /tmp/mutations.patch;

  RUN set -ex; \
    F=$(grep -rl "export function PollFooter" /src/apps/web/src | head -n1); \
    [ -n "${F}" ] || { echo "PollFooter not found"; exit 1; }; \
    sed -i 's/\(const isAttributionHidden = hideAttribution || poll\.space?\.hideAttribution\);/\1 || true;/' "${F}"; \
    grep -q "hideAttribution || true;" "${F}";

  RUN set -ex; \
    F=$(grep -rl "export function PoweredByLink" /src/apps/web/src | head -n1); \
    [ -n "${F}" ] || { echo "PoweredByLink not found"; exit 1; }; \
    cp /tmp/powered-by-link.tsx "${F}";

  RUN set -ex; \
    cd /src; \
    turbo prune --scope=@rallly/web --docker;

  RUN --mount=type=cache,id=pnpm,target=/pnpm/store \
    set -ex; \
      mkdir -p /app; \
      cd /app; \
      cp /src/package.json .; \
      cp -r /src/out/json/. .; \
      cp /src/out/pnpm-lock.yaml .; \
      pnpm install --frozen-lockfile; \
      cp -r /src/out/full/. .; \
      cp /src/turbo.json .; \
      pnpm db:generate; \
      pnpm build;

  RUN set -ex; \
    PRISMA_VERSION=$(node -p "const p=require('/app/packages/database/package.json'); (p.dependencies?.prisma || p.devDependencies?.prisma || '').replace(/^[\\^~]/,'')"); \
    [ -n "${PRISMA_VERSION}" ] || { echo "prisma version not found in packages/database/package.json"; exit 1; }; \
    mkdir -p /prisma; \
    cd /prisma; \
    npm init -y >/dev/null; \
    npm add prisma@${PRISMA_VERSION} --package-lock-only --ignore-scripts; \
    GRYPE_ALLOW_MAJOR="deepmerge-ts,@hono/node-server" eleven cve node /prisma; \
    npm ci;

  RUN set -ex; \
    D=/distroless${BUILD_ROOT}; \
    mkdir -p ${D}/prisma ${D}/node_modules /distroless/usr/lib /distroless/tmp; \
    cp -r /app/apps/web/.next/standalone/. ${D}/; \
    mkdir -p ${D}/apps/web/.next; \
    cp -r /app/apps/web/.next/static ${D}/apps/web/.next/static; \
    cp -r /app/apps/web/public ${D}/apps/web/public; \
    cp -r /app/packages/database/prisma/. ${D}/prisma/; \
    cp /app/packages/database/prisma.config.ts ${D}/; \
    cp -r /prisma/node_modules/. ${D}/node_modules/;

  RUN set -ex; \
    ENGINE=$(find /distroless${BUILD_ROOT}/node_modules -type f -name 'schema-engine-linux-musl*-openssl-3.0.x' | head -n1); \
    [ -n "${ENGINE}" ] || { echo "schema-engine binary not found"; find /distroless${BUILD_ROOT}/node_modules -name 'schema-engine*'; exit 1; }; \
    cp ${ENGINE} /distroless${BUILD_ROOT}/schema-engine; \
    chmod 755 /distroless${BUILD_ROOT}/schema-engine; \
    mkdir -p /distroless/lib; \
    cp -a /lib/ld-musl-*.so.1 /distroless/lib/; \
    ldd /distroless${BUILD_ROOT}/schema-engine | awk '/=>/ {print $3}' | while read -r LIB; do \
      [ -f "${LIB}" ] && cp -nL "${LIB}" /distroless/usr/lib/; \
    done;


# ╔═════════════════════════════════════════════════════╗
# ║                       IMAGE                         ║
# ╚═════════════════════════════════════════════════════╝
# :: HEADER
  FROM scratch

  ARG TARGETPLATFORM TARGETOS TARGETARCH TARGETVARIANT \
      APP_IMAGE APP_NAME APP_VERSION APP_ROOT APP_UID APP_GID \
      BUILD_ROOT APP_NO_CACHE

  ENV APP_IMAGE=${APP_IMAGE} \
      APP_NAME=${APP_NAME} \
      APP_VERSION=${APP_VERSION} \
      APP_ROOT=${APP_ROOT} \
      BUILD_ROOT=${BUILD_ROOT}

  ENV NODE_BIN=/usr/local/bin/node \
      NODE_ENV=production \
      PRISMA_SCHEMA_ENGINE_BINARY=${BUILD_ROOT}/schema-engine \
      NEXT_TELEMETRY_DISABLED=1 \
      HOME=${APP_ROOT} \
      PORT=3000 \
      HOSTNAME=0.0.0.0 \
      LOG_LEVEL=warn \
      API_BASE_URL="http://127.0.0.1:3000/api" \
      NEXT_PUBLIC_SELF_HOSTED="true" \
      S3_REGION="minio" \
      S3_BUCKET_NAME="rallly" \
      S3_ENDPOINT="https://minio:9000" \
      S3_ACCESS_KEY_ID="admin"

# :: MULTI-STAGE
  COPY --from=distroless-node / /
  COPY --from=distroless-localhealth / /
  COPY --from=build --chown=${APP_UID}:${APP_GID} /distroless/ /
  COPY --from=entrypoint /entrypoint /usr/local/bin/entrypoint

# :: MONITORING
  HEALTHCHECK --interval=5s --timeout=2s --start-period=5s \
    CMD ["/usr/local/bin/localhealth", "http://127.0.0.1:3000/api/status"]

# :: EXECUTE
  USER ${APP_UID}:${APP_GID}
  ENTRYPOINT ["/usr/local/bin/entrypoint"]