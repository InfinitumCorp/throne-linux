// Node entry for the vendored inf512-v1 TypeScript sources.
//
// The vendored files under third_party/inf512-v1/src are byte-identical to the
// upstream reference (see third_party/UPSTREAM.md) and import "./format.js"
// with .js specifiers. Node's --experimental-strip-types runs .ts directly but
// resolves relative specifiers literally, so we register a tiny loader that
// rewrites ./x.js -> ./x.ts in memory. The vendored files themselves are never
// modified, which is what keeps the frozen-envelope vectors meaningful.
//
// Usage from other modules:
//   import { loadInf512 } from "../scripts/inf512-loader.mjs";
//   const inf512 = await loadInf512();        // module namespace of index.ts (node path)
//   const web    = await loadInf512("./web.ts"); // WebCrypto GCM path
import { registerHooks } from "node:module";
import { pathToFileURL } from "node:url";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const HERE = dirname(fileURLToPath(import.meta.url));
const SRC = resolve(HERE, "..", "third_party", "inf512-v1", "src");

const hookMod = await import(pathToFileURL(join(HERE, "inf512-ts-hook.mjs")).href);
registerHooks({ resolve: (spec, ctx, next) => hookMod.resolve(spec, ctx, next) });

const DEFAULT_ENTRY = "index.ts";

export async function loadInf512(entry = DEFAULT_ENTRY) {
  const url = pathToFileURL(join(SRC, entry)).href;
  return import(url);
}

export default loadInf512;
