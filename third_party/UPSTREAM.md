# Vendored: inf512-v1 reference library

- Upstream repo: `InfinitumCorp/infinitum-crypto`, branch `feat/inf512-v1`
- Upstream commit SHA: `6d7b7751354059ee594cf3635e9cdf07780da371`
- Vendored unmodified (byte-identical): `src/format.ts`, `src/node.ts`, `src/index.ts`, `src/web.ts`,
  `vectors/inf512-v1.json`, `README.md`, `SECURITY-ENCRYPTION.md`.
- The frozen envelope spec lives in `inf512-v1/src/format.ts`; cross-language known-answer
  vectors in `inf512-v1/vectors/inf512-v1.json` are the contract — envelope bytes must not change.
- Byte-identity is enforced at test time by `tests/test-inf512.sh`, which compares the vendored
  files against this upstream commit (`git archive` / pinned SHA256 list) rather than trusting a
  hand-copied table here.

To update the vendor: copy from the upstream repo, update the SHA above, and re-run the tests.
Never edit these files in place; change the upstream and re-vendor.
