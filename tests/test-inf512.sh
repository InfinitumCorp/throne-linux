#!/bin/sh
# inf512-v1 tests for THRONE][LINUX.
#
# Drives the real call path (scripts/throne-seal.sh -> scripts/throne-seal.mjs
# -> third_party/inf512-v1) and checks it against the frozen known-answer
# vectors from upstream. Runs anywhere Node >= 24.7 exists; no build step.
#
#   sh tests/test-inf512.sh            # run everything
#   VERBOSE=1 sh tests/test-inf512.sh  # also show individual check lines
set -u

ROOT=$(cd "$(dirname "$0")/.." && pwd)
case "$(uname -s)" in
	*[MSYS]*|*[Cygnus]*) ROOT=$(cygpath -m "$ROOT") ;;
esac
SEAL="$ROOT/scripts/throne-seal.sh"
VECTORS="$ROOT/third_party/inf512-v1/vectors/inf512-v1.json"

command -v node >/dev/null || { echo "FATAL: node not found"; exit 1; }
[ -f "$VECTORS" ] || { echo "FATAL: vectors file missing: $VECTORS"; exit 1; }

PASS=0
FAIL=0
WORK=$(mktemp -d 2>/dev/null || mktemp -d -t inf512-test)
# Under MSYS/Cygwin, node.exe cannot see /tmp paths; use its native temp instead.
case "$(uname -s)" in
	*[MSYS]*|*[Cygnus]*) WORK=$(cygpath -m "$WORK") ;;
esac
trap 'rm -rf "$WORK"' EXIT
VERBOSE=${VERBOSE:-0}
VOUT=""
ok()   { PASS=$((PASS + 1)); VOUT="$VOUT ok: $1\n"; [ "$VERBOSE" = 1 ] && printf 'ok: %s\n' "$1"; return 0; }
fail() { FAIL=$((FAIL + 1)); printf 'FAIL: %s\n' "$1"; return 0; }
check() { # check <name> <condition-result>
	if [ "$2" = 0 ]; then ok "$1"; else fail "$1"; fi
}

echo "== inf512-v1: vendored library byte-identity =="
# Vendored sources must match the SHA256 list pinned in third_party/UPSTREAM.md
# (upstream commit 6d7b7751354059ee594cf3635e9cdf07780da371).
node -e "
const { createHash } = require('node:crypto');
const fs = require('node:fs');
const path = require('node:path');
const root = '$ROOT';
// LF-normalized pins (see third_party/UPSTREAM.md): identical on Windows and Linux.
const EXPECTED = {
  'format.ts': '055084e18feb201ed3a452f339aa37b3139e7c79539cd48446c9d21986b17570',
  'index.ts':  '4de8bbb96a3dff8e7ea552c4c52bd28bbfd4da94b402d29760430d13a7050765',
  'node.ts':   'adada808100b7f8930baa1605b5e5e63788ddb514fb3778fd6abd1d372ea75b3',
  'web.ts':    '1ad83b1534c442d5e8b153b14fd1d6c8b70e647df1dfe9cdf7a436bedbdde14a',
};
let bad = 0;
for (const [name, want] of Object.entries(EXPECTED)) {
  const raw = fs.readFileSync(path.join(root, 'third_party', 'inf512-v1', 'src', name));
  const got = createHash('sha256').update(raw.toString('utf8').replace(/\r\n/g, '\n')).digest('hex');
  if (got !== want) { console.log('VENDOR-MISMATCH ' + name + ' got=' + got); bad++; }
}
process.exit(bad ? 1 : 0);
" && ok "vendored inf512-v1 sources are byte-identical to upstream (LF-normalized)" || fail "vendored sources diverged from upstream pins"

echo "== inf512-v1: known-answer vectors (frozen envelope) =="
node -e "
import { readFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';
const V = JSON.parse(readFileSync(pathToFileURL('$VECTORS'), 'utf8'));
const inf = (await import(pathToFileURL('$ROOT/scripts/inf512-loader.mjs'))).loadInf512 ?
  await (await import(pathToFileURL('$ROOT/scripts/inf512-loader.mjs'))).loadInf512() : null;
if (!inf) { console.log('KAT-FAIL loader'); process.exit(1); }
const hx = (s) => new Uint8Array(Buffer.from(s, 'hex'));
const eqHex = (a, b) => Buffer.from(a).toString('hex') === b.toLowerCase();
let bad = 0;
const t = (name, cond) => { if (!cond) { console.log('KAT-FAIL ' + name); bad++; } };

for (const c of V.sha512)       t('sha512',        eqHex(inf.sha512(hx(c.input)), c.digest));
for (const c of V.hmacSha512)   t('hmacSha512',    eqHex(inf.hmacSha512(hx(c.key), hx(c.data)), c.mac));
for (const c of V.hkdfSha512)   t('hkdfSha512',    eqHex(inf.hkdfSha512(hx(c.master), hx(c.salt), c.info, c.length), c.okm));
for (const c of V.gcm) {
  const env = inf.sealGcm(hx(c.master), c.info, hx(c.plaintext), { salt: hx(c.salt), nonce: hx(c.nonce) });
  t('gcm.seal envelope bytes', eqHex(env, c.envelope));
  const pt = inf.openGcm(hx(c.master), c.info, hx(c.envelope));
  t('gcm.open roundtrip', eqHex(pt, c.plaintext));
}
for (const c of V.xtsRaw) {
  t('xtsRaw enc', eqHex(inf.xtsRaw(hx(c.key), hx(c.tweak), hx(c.plaintext), true), c.ciphertext));
  t('xtsRaw dec', eqHex(inf.xtsRaw(hx(c.key), hx(c.tweak), hx(c.ciphertext), false), c.plaintext));
}
for (const c of V.xtsEnvelope) {
  const env = inf.sealXts(hx(c.master), c.info, hx(c.plaintext), hx(c.tweak), { salt: hx(c.salt) });
  t('xtsEnvelope bytes', eqHex(env, c.envelope));
  const pt = inf.openXts(hx(c.master), c.info, hx(c.envelope));
  t('xtsEnvelope open', eqHex(pt, c.plaintext));
}
for (const c of V.argon2idMaster) {
  const m = inf.argon2idMaster(hx(c.password), hx(c.salt), c.info,
    { memory: c.memoryKiB, passes: c.passes, parallelism: c.parallelism });
  t('argon2idMaster', eqHex(m, c.master));
}
// negative: equal XTS halves must be rejected
{
  let threw = false;
  try { inf.xtsRaw(hx(V.negative.xtsEqualHalvesKey), new Uint8Array(16), hx('00112233445566778899aabbccddeeff'), true); }
  catch { threw = true; }
  t('negative.xtsEqualHalves rejected', threw);
}
process.exit(bad ? 1 : 0);
" && ok "KAT vectors reproduced (sha512,hmac,hkdf,gcm,xtsRaw,xtsEnvelope,argon2id,negatives)" \
	|| fail "KAT vectors reproduction"

echo "== inf512-v1: node vs WebCrypto parity (GCM path) =="
node -e "
import('./scripts/inf512-loader.mjs').then(async (m) => {
  const n = await m.loadInf512();
  const w = await m.loadInf512('./web.ts');
  const master = new Uint8Array(64); crypto.getRandomValues(master);
  const info = 'inf512-v1|throne-linux|parity|test-1';
  const pt = new TextEncoder().encode('THRONE][LINUX node/web envelope parity');
  const salt = new Uint8Array(32).fill(3), nonce = new Uint8Array(12).fill(4);
  const a = Buffer.from(n.sealGcm(master, info, pt, { salt, nonce }));
  const b = Buffer.from(await w.sealGcm(master, info, pt, { salt, nonce }));
  const openBack = Buffer.from(await w.openGcm(master, info, new Uint8Array(a)));
  process.exit(a.equals(b) && openBack.equals(pt) ? 0 : 1);
});
" && ok "sealGcm/openGCM identical between node.ts and web.ts paths" \
	|| fail "node vs WebCrypto GCM parity"

# --- variables used by the CLI sections below ---
export INF512_MASTER_KEY=$("$SEAL" keygen)
PURPOSE=records ID=device-42
PLAIN="$WORK/record.txt"
printf 'THRONE][LINUX persistence recovery hint 2026-12-06\nline two\x00binary-safe' > "$PLAIN"

echo "== inf512-v1: throne-seal round-trip through the real call path =="
"$SEAL" seal "$PURPOSE" "$ID" "$PLAIN" > "$WORK/rec.b64" &&
	"$SEAL" open "$PURPOSE" "$ID" < "$WORK/rec.b64" > "$WORK/rec.out"
cmp -s "$PLAIN" "$WORK/rec.out"; check "GCM record seal->open is byte-identical" $?

"$SEAL" seal-file files "$ID" "$PLAIN" "$WORK/file.env" &&
	"$SEAL" open-file files "$ID" "$WORK/file.env" "$WORK/file.out"
cmp -s "$PLAIN" "$WORK/file.out"; check "XTS file seal-file->open-file is byte-identical" $?

echo "== inf512-v1: tamper detection =="
"$SEAL" seal "$PURPOSE" "$ID" "$PLAIN" > "$WORK/tamper.b64"
node -e "
const fs=require('fs');
const s=fs.readFileSync('$WORK/tamper.b64','utf8').trim();
const b=Buffer.from(s,'base64'); b[b.length-1]^=1;
fs.writeFileSync('$WORK/tamper.flipped', b.toString('base64'));
"
if "$SEAL" open "$PURPOSE" "$ID" < "$WORK/tamper.flipped" > /dev/null 2>&1; then
	fail "flipping one ciphertext byte must make open fail"
else
	ok "flipping one ciphertext byte makes open fail"
fi

cp "$WORK/file.env" "$WORK/file-tamper.env"
printf '\001' | dd of="$WORK/file-tamper.env" bs=1 seek=20 conv=notrunc status=none
if "$SEAL" open-file files "$ID" "$WORK/file-tamper.env" /dev/null 2>/dev/null; then
	fail "XTS+HMAC: flipping one body byte must make open-file fail"
else
	ok "XTS+HMAC: flipping one body byte makes open-file fail"
fi

echo "== inf512-v1: wrong key / wrong purpose / wrong id =="
SAVED_KEY=$INF512_MASTER_KEY
INF512_MASTER_KEY=$("$SEAL" keygen)
if "$SEAL" open "$PURPOSE" "$ID" < "$WORK/rec.b64" > /dev/null 2>&1; then
	fail "opening with a different master key must fail"
else
	ok "opening with a different master key fails"
fi
INF512_MASTER_KEY=$SAVED_KEY

if "$SEAL" open other-purpose "$ID" < "$WORK/rec.b64" > /dev/null 2>&1; then
	fail "opening with a different purpose in the info string must fail"
else
	ok "wrong purpose (info string) fails"
fi
if "$SEAL" open "$PURPOSE" other-id < "$WORK/rec.b64" > /dev/null 2>&1; then
	fail "opening with a different record id in the info string must fail"
else
	ok "wrong record id (info string) fails"
fi

echo "== inf512-v1: XTS minimum length enforcement =="
head -c 8 /dev/zero > "$WORK/tiny.bin"
if "$SEAL" seal-file files tiny "$WORK/tiny.bin" "$WORK/tiny.env" 2>/dev/null; then
	fail "XTS with <16-byte plaintext must be refused"
else
	ok "XTS refuses plaintext under 16 bytes"
fi

echo "== inf512-v1: migration of pre-existing plaintext =="
printf 'legacy plaintext config value' > "$WORK/legacy.txt"
"$SEAL" migrate "$PURPOSE" "$ID" "$WORK/legacy.txt" "$WORK/migrated.bin"
node -e "
const fs=require('fs');
const b=fs.readFileSync('$WORK/migrated.bin');
process.exit(b.length>8 && b.slice(0,4).toString()==='INF5' ? 0 : 1);
" && ok "migrate seals legacy plaintext as INF5 GCM" || fail "migrate did not produce an INF5 envelope"
# throne-seal open consumes base64; encode the binary envelope first.
base64 "$WORK/migrated.bin" | tr -d '\n' > "$WORK/migrated.b64"
"$SEAL" open "$PURPOSE" "$ID" < "$WORK/migrated.b64" > "$WORK/legacy-out.txt"
cmp -s "$WORK/legacy.txt" "$WORK/legacy-out.txt" \
	&& ok "migrated envelope opens to original plaintext" || fail "migrated envelope does not round-trip"
"$SEAL" migrate "$PURPOSE" "$ID" "$WORK/migrated.bin" "$WORK/migrated-again.bin"
cmp -s "$WORK/migrated.bin" "$WORK/migrated-again.bin" \
	&& ok "migrate on an already-sealed INF5 envelope leaves bytes unchanged" || fail "double migrate changed sealed data"

echo "== inf512-v1: no-master-key behaviour (fails loudly, no silent fallback at this layer) =="
env -u INF512_MASTER_KEY "$SEAL" seal x y "$PLAIN" >/dev/null 2>"$WORK/nokey.err"
[ $? -eq 2 ] && ok "missing INF512_MASTER_KEY exits non-zero (loud failure)" || fail "missing key did not exit non-zero"
grep -q "INF512_MASTER_KEY" "$WORK/nokey.err" \
	&& ok "missing-key error names the variable" || fail "missing-key error unclear"

echo "== inf512-v1: empty/bad master key values =="
INF512_MASTER_KEY="" "$SEAL" seal x y "$PLAIN" >/dev/null 2>&1; [ $? -ne 0 ] \
	&& ok "empty INF512_MASTER_KEY refused" || fail "empty key accepted"
INF512_MASTER_KEY="tooshort" "$SEAL" seal x y "$PLAIN" >/dev/null 2>&1; [ $? -ne 0 ] \
	&& ok "malformed INF512_MASTER_KEY refused" || fail "bad key format accepted"

echo
echo "== result: $PASS passed, $FAIL failed =="
[ "$FAIL" -eq 0 ]
