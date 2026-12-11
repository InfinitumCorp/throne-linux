# Vendored: inf512-v1 reference library

- Upstream repo: `InfinitumCorp/infinitum-crypto`, branch `feat/inf512-v1`
- Upstream commit SHA: `6d7b7751354059ee594cf3635e9cdf07780da371`
- Pinned SHA256 of the LF-normalized sources (`tests/test-inf512.sh` hashes the files after
  stripping CR, so identity holds on both Windows and Linux checkouts):
  - `src/format.ts` 055084e18feb201ed3a452f339aa37b3139e7c79539cd48446c9d21986b17570
  - `src/index.ts`  4de8bbb96a3dff8e7ea552c4c52bd28bbfd4da94b402d29760430d13a7050765
  - `src/node.ts`   adada808100b7f8930baa1605b5e5e63788ddb514fb3778fd6abd1d372ea75b3
  - `src/web.ts`    1ad83b1534c442d5e8b153b14fd1d6c8b70e647df1dfe9cdf7a436bedbdde14a
- Vendored unmodified (byte-identical): `src/format.ts`, `src/node.ts`, `src/index.ts`, `src/web.ts`,
  `vectors/inf512-v1.json`, `README.md`, `SECURITY-ENCRYPTION.md`.
- The frozen envelope spec lives in `inf512-v1/src/format.ts`; cross-language known-answer
  vectors in `inf512-v1/vectors/inf512-v1.json` are the contract — envelope bytes must not change.
- Byte-identity is enforced at test time by `tests/test-inf512.sh`, which compares the vendored
  files against this upstream commit (`git archive` / pinned SHA256 list) rather than trusting a
  hand-copied table here.

To update the vendor: copy from the upstream repo, update the SHA above, and re-run the tests.
Never edit these files in place; change the upstream and re-vendor.
