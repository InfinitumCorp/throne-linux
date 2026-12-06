#!/bin/sh
# throne-seal.sh — thin wrapper for scripts/throne-seal.mjs (inf512-v1 sealing).
# Fails loudly when Node is missing or INF512_MASTER_KEY is unset (the Node
# tool enforces the key; this wrapper just checks prerequisites).
set -eu

HERE=$(cd "$(dirname "$0")" && pwd)
# Resolve the native Windows path when running under an MSYS/Cygwin shell
# (node.exe does not understand /c/... paths), keeping POSIX behaviour elsewhere.
case "$(uname -s)" in
	*[MSYS]*|*[Cygnus]*) HERE=$(cygpath -m "$HERE") ;;
esac

command -v node >/dev/null || {
	echo "throne-seal: node is required but was not found in PATH" >&2
	exit 2
}

exec node "$HERE/throne-seal.mjs" "$@"
