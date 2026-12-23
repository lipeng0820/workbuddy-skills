#!/bin/bash
# Offline self-test of the WASM keystream + XOR decrypt chain (no WeChat needed).
set -euo pipefail
SCRIPTS="$(cd "$(dirname "$0")" && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
SEED=705092627

python3 - "$TMP/plain.bin" <<'PY'
import os, sys
out = sys.argv[1]
head = b"\x00\x00\x00\x1cftypisom\x00\x00\x02\x00isomiso2mp41" + b"\x00" * 16
data = head + os.urandom(200000 - len(head))
open(out, "wb").write(data)
PY

node "$SCRIPTS/gen_keystream.js" "$SEED" "$TMP/ks.bin"
python3 - "$TMP/plain.bin" "$TMP/ks.bin" "$TMP/enc.bin" <<'PY'
import sys
plain = open(sys.argv[1], "rb").read()
ks = open(sys.argv[2], "rb").read()
out = bytearray(plain)
for i in range(131072):
    out[i] ^= ks[i]
open(sys.argv[3], "wb").write(out)
PY

python3 "$SCRIPTS/decrypt.py" -i "$TMP/enc.bin" -o "$TMP/dec.bin" --seed "$SEED" >/dev/null
python3 - "$TMP/plain.bin" "$TMP/dec.bin" <<'PY'
import sys
plain, dec = open(sys.argv[1], "rb").read(), open(sys.argv[2], "rb").read()
assert len(plain) == len(dec), "length mismatch"
assert dec[:32] == plain[:32], "ftyp header not recovered"
assert dec[131072:] == plain[131072:], "plaintext tail mismatch"
print("SELFTEST OK: 131072-byte header decrypted and tail preserved")
PY
