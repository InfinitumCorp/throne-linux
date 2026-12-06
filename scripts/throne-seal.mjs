#!/usr/bin/env node
// throne-seal — inf512-v1 sealing tool for THRONE][LINUX build/ops secrets.
//
// Seals files and records with 512-bit key material using the vendored,
// unmodified reference library (third_party/inf512-v1). Envelope bytes are the
// frozen INF5 format; known-answer vectors in tests/test-inf512.sh are the contract.
//
//   GCM   (records, tokens, config values) : seal/open/migrate
//   XTS+HMAC (whole files >= 16 bytes)     : seal-file/open-file
//   Key generation                          : keygen
//
// Master key: environment variable INF512_MASTER_KEY — exactly 64 bytes as
// 128 hex chars or 88 base64 chars (64 base64url chars also accepted).
// It is read per invocation, never written to disk by this tool, and must
// never be committed. Generate one with: scripts/throne-seal.sh keygen
//
// Info string binds product/purpose/id: inf512-v1|throne-linux|<purpose>|<id>.
// Both sides must pass the same purpose/id or opening fails (tested).
//
// Exit codes: 0 ok, 1 authentication/wrong-key/wrong-info failure,
// 2 usage or missing master key (fails loudly; no plaintext fallback here —
// callers who want one must check INF512_MASTER_KEY themselves and decide).
import { loadInf512 } from "./inf512-loader.mjs";
import { readFileSync, writeFileSync } from "node:fs";
import { argv, exit, stdout, stderr, env, stdin } from "node:process";

const PRODUCT = "throne-linux";
const USAGE = `usage:
  throne-seal keygen                                   # print a fresh 512-bit master key (hex)
  throne-seal seal      <purpose> <id> <infile>        # GCM-seal a record/config value -> stdout (base64)
  throne-seal open      <purpose> <id>                 # open stdin (base64 GCM envelope) -> plaintext stdout
  throne-seal seal-file <purpose> <id> <infile> <outfile>
  throne-seal open-file <purpose> <id> <infile> <outfile>
  throne-seal migrate   <purpose> <id> <legacy.plaintext | sealed> <outfile>
`;

const die = (msg, code = 2) => { stderr.write(`throne-seal: ${msg}\n`); exit(code); };

function readMaster() {
	const raw = env.INF512_MASTER_KEY;
	if (!raw) {
		die("INF512_MASTER_KEY is not set — refusing to produce plaintext output. " +
			"Generate one with: scripts/throne-seal.sh keygen");
	}
	let m = null;
	if (/^[0-9a-fA-F]{128}$/.test(raw)) m = Buffer.from(raw, "hex");
	else if (/^[A-Za-z0-9+/]+={0,2}$/.test(raw) && raw.length % 4 === 0 && raw.length <= 88) {
		m = Buffer.from(raw, "base64");
	}
	if (!m || m.length !== 64) {
		die("INF512_MASTER_KEY must decode to exactly 64 bytes (128 hex chars or base64)");
	}
	return new Uint8Array(m);
}

function infoOf(purpose, id) {
	if (!purpose || !id) die("purpose and id are required");
	for (const part of [purpose, id]) if (part.includes("|")) die("purpose/id must not contain '|'");
	return `${"inf512-v1"}|${PRODUCT}|${purpose}|${id}`;
}

const b64 = (u8) => Buffer.from(u8).toString("base64");
const unb64 = (s) => new Uint8Array(Buffer.from(s.trim(), "base64"));

async function main() {
	const [cmd, ...rest] = argv.slice(2);
	const inf = await loadInf512();

	switch (cmd) {
		case "keygen": {
			stdout.write(b64(inf.randomMaster()) + "\n");
			return;
		}
		case "seal": {
			const [purpose, id, infile] = rest;
			if (!purpose || !id || !infile) die(USAGE);
			const pt = readFileSync(infile);
			stdout.write(b64(inf.sealGcm(readMaster(), infoOf(purpose, id), new Uint8Array(pt))) + "\n");
			return;
		}
		case "open": {
			const [purpose, id] = rest;
			if (!purpose || !id) die(USAGE);
			const chunks = [];
			for await (const c of stdin) chunks.push(c);
			const envBytes = unb64(Buffer.concat(chunks).toString("utf8"));
			try {
				stdout.write(Buffer.from(inf.openGcm(readMaster(), infoOf(purpose, id), envBytes)));
			} catch (e) {
				die(`${e.message} (wrong key, wrong purpose/id, or tampered envelope?)`, 1);
			}
			return;
		}
		case "seal-file": {
			const [purpose, id, infile, outfile] = rest;
			if (!purpose || !id || !infile || !outfile) die(USAGE);
			const pt = readFileSync(infile);
			if (pt.length < 16) die("XTS needs at least 16 bytes of plaintext");
			const tweak = inf.tweakFromSector(0n); // whole-file envelope: single fixed-position record
			writeFileSync(outfile, Buffer.from(inf.sealXts(readMaster(), infoOf(purpose, id), new Uint8Array(pt), tweak)), { mode: 0o600 });
			return;
		}
		case "open-file": {
			const [purpose, id, infile, outfile] = rest;
			if (!purpose || !id || !infile || !outfile) die(USAGE);
			try {
				const pt = inf.openXts(readMaster(), infoOf(purpose, id), new Uint8Array(readFileSync(infile)));
				writeFileSync(outfile, Buffer.from(pt));
			} catch (e) {
				die(`${e.message} (wrong key, wrong purpose/id, or tampered file?)`, 1);
			}
			return;
		}
		case "migrate": {
			const [purpose, id, infile, outfile] = rest;
			if (!purpose || !id || !infile || !outfile) die(USAGE);
			// Only call on data known to be legacy plaintext or an existing INF5 envelope.
			writeFileSync(outfile, Buffer.from(inf.migrateToGcm(readMaster(), infoOf(purpose, id), new Uint8Array(readFileSync(infile)))));
			return;
		}
		default:
			die(USAGE);
	}
}

main().catch((e) => { stderr.write(`throne-seal: ${e.message}\n`); exit(2); });
