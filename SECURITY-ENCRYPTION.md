# Security: encryption at rest (inf512-v1)

**There is no "AES-512".** Where this document says *512-bit key material* (house name **inf512-v1**)
it means: a 512-bit master key, AES-256-XTS (which consumes a 512-bit key as two 256-bit halves),
AES-256-GCM, HKDF-SHA-512, HMAC-SHA-512, SHA-512, Argon2id. Not FIPS validated.

THRONE][LINUX is an amnesic live OS: by default nothing is written to any disk at all. Encryption
at rest therefore applies to (a) the optional persistent volume and (b) sealed build/ops secret
files handled by this repository's tooling.

## What is covered

| Data | Where | Protection |
|---|---|---|
| Persistent volume (`/home`) on the live USB | `live/config/includes.chroot/usr/sbin/throne-persistence-create` | LUKS2, **AES-256-XTS with a pinned 512-bit data key**, Argon2id passphrase KDF. The realized cipher parameters are printed when the volume is created and reported at boot (`THRONE-INFO persistence-cipher=` in `boot-report`). |
| Sealed files (>= 16 bytes): recovery keys, private build config, ops secrets staged outside git | `scripts/throne-seal.*` | inf512-v1 XTS+HMAC envelope: AES-256-XTS (512-bit key from HKDF-SHA-512) plus HMAC-SHA-512 over header/salt/tweak/ciphertext/info, verified in constant time before decryption |
| Sealed records / config values / tokens | `scripts/throne-seal.*` | inf512-v1 GCM envelope: AES-256-GCM, fresh random 96-bit nonce, AAD = 8-byte header + info string |

The envelope format is the frozen INF5 wire format from the vendored reference library:
`"INF5" | version=1 | alg | kdf=1 | flags=0 | salt(32) | nonce(12)/tweak(16) | ciphertext | tag(16)/mac(64)`,
alg 1 = GCM, alg 2 = XTS+HMAC. Envelope bytes are contract-checked against upstream known-answer
vectors in `tests/test-inf512.sh`; they must not change.

## Master keys

- `throne-seal` reads **one master key per environment** from `INF512_MASTER_KEY`: exactly 64 random
  bytes, hex (128 chars) or base64. Generate with `scripts/throne-seal.sh keygen`.
- The key is read per invocation and never written to disk by the tool. It must never be committed;
  this repository is public. Distribute it through your platform keystore or secrets channel.
- Info strings bind product, purpose and id — `inf512-v1|throne-linux|<purpose>|<id>` — so a record
  sealed for one purpose/id cannot be opened under another even with the same master key.
  Both sides must pass the same purpose/id.
- Rotation: re-seal with a new master key (`open`, then `seal`/`seal-file` under the new key).
  Old envelopes stay readable while the old key is retained; there is no in-place rotation.
- Missing key behaviour: `throne-seal` refuses to run without `INF512_MASTER_KEY` and exits non-zero.
  It does not silently fall back to plaintext; callers that want a plaintext fallback must make that
  decision explicitly. (The product itself — the amnesic live session — has no secrets to protect.)

## Migration

`throne-seal migrate <purpose> <id> <in> <out>` wraps legacy plaintext as a GCM envelope; data that
already carries a valid INF5 header passes through unchanged. Call it only on data you know is
legacy: plaintext that happens to begin with a valid 8-byte INF5 header would be left as-is.

## What is deliberately NOT covered

- **Transport/Traffic**: Tor routing, firewalling and network confidentiality are the OS's network
  design, not this document.
- **The LUKS2 volume's metadata and header integrity** (rollback/replay of the whole volume) — LUKS2
  has its own header protection; whole-volume rollback is out of scope here, as is per-envelope
  rollback of sealed files (an attacker with write access can replace one valid envelope with another
  older valid one; keep your own manifest if that matters).
- **Searchable/derived fields**: anything you need to query on stays plaintext by design.
- **Key storage on the running system**: a compromised running process holding `INF512_MASTER_KEY`
  (or an unlocked live session) is beyond this layer; so are cold-boot attacks after use.
- **Image signing / release signing**: CI builds unsigned test ISOs; release signing uses offline
  OpenPGP keys per `docs/DESIGN.md` ("Update and signing model"), not inf512 envelopes.
- **Third-party internals**: Debian packages, cryptsetup internals, firmware.

## Limits

- XTS alone gives confidentiality only; authentication comes from the HMAC layer over each envelope.
- XTS needs plaintext >= 16 bytes (enforced); equal XTS key halves are rejected.
- Random 96-bit GCM nonces are safe to ~2^32 messages per subkey; every envelope gets a fresh salt,
  hence its own HKDF subkey.
- The vendored reference is Node/TypeScript. Build hosts run `scripts/throne-seal.sh`, which needs
  Node >= 24.7. The live image itself needs only cryptsetup/LUKS2 (no runtime dependency on this tool).

## Testing

`sh tests/test-inf512.sh` covers: vendor byte-identity against upstream, all known-answer vectors
(`third_party/inf512-v1/vectors/inf512-v1.json`, frozen), node-vs-WebCrypto parity, round-trips
through the real CLI call path, tamper detection (one flipped byte must fail), wrong-key /
wrong-purpose / wrong-id failures, the 16-byte XTS minimum, migration of legacy plaintext and of
already-sealed data, and loud failure without a configured master key.
