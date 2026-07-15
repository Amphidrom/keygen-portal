#!/bin/sh
set -e

# Written to /tmp (served via nginx alias) because /usr/share/nginx/html is
# root-owned and may sit on a read-only rootfs in k8s; /tmp is writable for
# the unprivileged nginx user anyway.
# Unset vars become empty strings, which fall through to the build-time
# fallbacks baked in by vite.config.runtime.ts (`||` semantics).
cat > /tmp/config.js <<EOF
globalThis.__KEYGEN_CONFIG__ = {
  VITE_KEYGEN_HOST: "${VITE_KEYGEN_HOST}",
  VITE_KEYGEN_MODE: "${VITE_KEYGEN_MODE}",
  VITE_KEYGEN_AUTHENTICATION_SCHEME: "${VITE_KEYGEN_AUTHENTICATION_SCHEME}",
  VITE_KEYGEN_EDITION: "${VITE_KEYGEN_EDITION}",
  VITE_KEYGEN_VERSION: "${VITE_KEYGEN_VERSION}",
  VITE_KEYGEN_ACCOUNT_ID: "${VITE_KEYGEN_ACCOUNT_ID}",
  VITE_KEYGEN_DEFAULT_PLAN_ID: "${VITE_KEYGEN_DEFAULT_PLAN_ID}",
  VITE_LOGODEV_TOKEN: "${VITE_LOGODEV_TOKEN}",
  VITE_SENTRY_DSN: "${VITE_SENTRY_DSN}",
  VITE_SENTRY_ENVIRONMENT: "${VITE_SENTRY_ENVIRONMENT}",
  VITE_FATHOM_SITE_ID: "${VITE_FATHOM_SITE_ID}"
};
EOF
