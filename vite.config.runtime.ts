import { defineConfig, loadEnv, mergeConfig, type PluginOption } from "vite"
import baseConfig from "./vite.config"

// All import.meta.env keys read by src/keygen/config.ts. When upstream adds a
// new VITE_* key, add it here (and to docker/entrypoint.sh) to make it
// runtime-configurable — no upstream file needs to change.
const RUNTIME_KEYS = [
  "VITE_KEYGEN_HOST",
  "VITE_KEYGEN_MODE",
  "VITE_KEYGEN_AUTHENTICATION_SCHEME",
  "VITE_KEYGEN_EDITION",
  "VITE_KEYGEN_VERSION",
  "VITE_KEYGEN_ACCOUNT_ID",
  "VITE_KEYGEN_DEFAULT_PLAN_ID",
  "VITE_LOGODEV_TOKEN",
  "VITE_SENTRY_DSN",
  "VITE_SENTRY_ENVIRONMENT",
  "VITE_FATHOM_SITE_ID",
] as const

// Replaces `import.meta.env.<KEY>` with `globalThis.__KEYGEN_ENV__.<KEY>` — a
// plain entity name, the only kind of runtime expression esbuild's `define`
// accepts. __KEYGEN_ENV__ is assembled by an injected inline script that
// merges the runtime values from /config.js (written by docker/entrypoint.sh
// at container start; empty strings mean "unset") over the build-time
// fallbacks. Unlike sed-style placeholder strings, the entity name cannot be
// constant-folded away by the minifier.
function runtimeConfig(env: Record<string, string>): PluginOption {
  const fallback = Object.fromEntries(
    RUNTIME_KEYS.map((key) => [key, env[key] ?? ""]),
  )

  const mergeSnippet = `;(function () {
  var merged = ${JSON.stringify(fallback)}
  var runtime = globalThis.__KEYGEN_CONFIG__ || {}
  for (var key in runtime) if (runtime[key]) merged[key] = runtime[key]
  globalThis.__KEYGEN_ENV__ = merged
})()`

  return {
    name: "runtime-config",
    config: () => ({
      define: Object.fromEntries(
        RUNTIME_KEYS.map((key) => [
          `import.meta.env.${key}`,
          `globalThis.__KEYGEN_ENV__.${key}`,
        ]),
      ),
    }),
    // index.html stays untouched: /config.js and the merge snippet are
    // injected here. Both are classic scripts, so they run during parsing —
    // before the deferred module entry executes.
    transformIndexHtml: () => [
      {
        tag: "script",
        attrs: { src: "/config.js" },
        injectTo: "head-prepend",
      },
      {
        tag: "script",
        children: mergeSnippet,
        injectTo: "head",
      },
    ],
  }
}

export default defineConfig((configEnv) => {
  const env = loadEnv(configEnv.mode, process.cwd(), "")
  return mergeConfig(baseConfig(configEnv), {
    plugins: [runtimeConfig(env)],
  })
})
