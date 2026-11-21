FROM node:22-alpine AS builder

WORKDIR /app

ENV PNPM_HOME="/pnpm"
ENV PATH="$PNPM_HOME:$PATH"

ENV VITE_KEYGEN_HOST=api.keygen.localhost
ENV VITE_KEYGEN_VERSION=1.8
ENV VITE_KEYGEN_ACCOUNT_ID=00000000-0000-0000-0000-000000000000
ENV VITE_KEYGEN_EDITION=CE
ENV VITE_KEYGEN_MODE=singleplayer
ENV VITE_SENTRY_DSN=
ENV VITE_SENTRY_ENVIRONMENT=production

RUN corepack enable && corepack prepare pnpm@10.23.0 --activate

COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./

RUN pnpm install --frozen-lockfile

COPY . .

# build with the fork's runtime-config wrapper (vite.config.runtime.ts) so the
# VITE_* values above are only fallbacks — the container env wins at startup
RUN pnpm generate:routes && pnpm exec tsc -b && pnpm exec vite build --config vite.config.runtime.ts


# unprivileged variant: runs as UID 101, no chown at startup — works under
# k8s securityContext (runAsNonRoot, dropped capabilities).
# Official image instead of nginxinc/nginx-unprivileged, which has no 1.30.7
# (NGINX2Root fix, CVE-2026-123007 et al.) yet; the RUN below and the temp
# paths in docker/nginx.conf mirror its changes. Switch back once
# nginx-unprivileged:1.30.7-alpine exists.
FROM nginx:1.30.7-alpine AS runner

RUN sed -i -e '/^user /d' -e 's,^pid .*,pid /tmp/nginx.pid;,' /etc/nginx/nginx.conf \
    && chown -R 101:0 /var/cache/nginx \
    && chmod -R g+w /var/cache/nginx

COPY ./docker/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=builder /app/dist /usr/share/nginx/html

# --chmod instead of RUN chmod: the image user (101) may not chmod root-owned files
COPY --chmod=0755 ./docker/entrypoint.sh /docker-entrypoint.d/99-config.sh

EXPOSE 5678

USER 101

CMD ["nginx", "-g", "daemon off;"]