// Module-loader hook for the vendored inf512-v1 sources.
//
// The vendored files (third_party/inf512-v1/src, byte-identical to upstream,
// see third_party/UPSTREAM.md) import sibling modules with ".js" specifiers.
// Node's --experimental-strip-types runs .ts directly but resolves relative
// specifiers literally, so this hook rewrites ./x.js -> ./x.ts in memory.
// The vendored files themselves are never modified.
export function resolve(specifier, context, next) {
	if (specifier.startsWith("./") && specifier.endsWith(".js")) {
		return next(`${specifier.slice(0, -3)}.ts`, context);
	}
	return next(specifier, context);
}
