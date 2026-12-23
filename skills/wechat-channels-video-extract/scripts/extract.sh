#!/bin/bash
# One-shot passive capture + decrypt for WeChat Channels videos.
# Does NOT touch WeChat itself; waits for WeChat's own network requests.
set -uo pipefail

SCRIPTS="$(cd "$(dirname "$0")" && pwd)"
OUT="${1:-$HOME/Desktop/finder_video.mp4}"
WAIT="${2:-45}"
PORT="${3:-9090}"
TARGET_EK="${4:-}"   # optional encfilekey prefix to wait for (avoids autoplay next video)
URLS_FILE="/tmp/finder_urls_$$.jsonl"
MITM_LOG="/tmp/finder_mitm_$$.log"
ENC_FILE="/tmp/finder_enc_$$.mp4"
SR_UUID="$(scutil --nc list 2>/dev/null | grep -i 'Shadowrocket' | sed -n 's/.*  \([A-F0-9-]\{36\}\) .*/\1/p' | head -1)"
SERVICES=("Wi-Fi" "Ethernet" "USB 10/100/1000 LAN" "Thunderbolt Bridge" "Shadowrocket" "Outline 服务器" "Tailscale")
MITM_PID=""
MITMDUMP="$(command -v mitmdump 2>/dev/null || echo "$HOME/.local/bin/mitmdump")"
if [ ! -x "$MITMDUMP" ]; then
  echo "mitmdump not found. Install: brew install mitmproxy  OR  python3 -m pip install --user mitmproxy" >&2
  exit 2
fi

cleanup() {
  for s in "${SERVICES[@]}"; do
    networksetup -setwebproxystate "$s" off 2>/dev/null
    networksetup -setsecurewebproxystate "$s" off 2>/dev/null
  done
  [ -n "$MITM_PID" ] && kill "$MITM_PID" 2>/dev/null
  [ -n "$SR_UUID" ] && scutil --nc start "$SR_UUID" 2>/dev/null
  rm -f "$URLS_FILE" "$ENC_FILE" "$MITM_LOG"
}
trap cleanup EXIT

echo "[1/5] Temporarily stopping Shadowrocket VPN (utun7 bypasses system proxy)..."
[ -n "$SR_UUID" ] && scutil --nc stop "$SR_UUID" 2>/dev/null
sleep 1

echo "[2/5] Starting mitmdump with Finder capture addon on port $PORT..."
: > "$URLS_FILE"
FINDER_URLS_FILE="$URLS_FILE" "$MITMDUMP" --listen-host 127.0.0.1 --listen-port "$PORT" \
  -s "$SCRIPTS/mitm_addon.py" > "$MITM_LOG" 2>&1 &
MITM_PID=$!
sleep 2

echo "[3/5] Setting system HTTP/HTTPS proxy to 127.0.0.1:$PORT..."
for s in "${SERVICES[@]}"; do
  networksetup -setwebproxy "$s" 127.0.0.1 "$PORT" 2>/dev/null
  networksetup -setsecurewebproxy "$s" 127.0.0.1 "$PORT" 2>/dev/null
done

echo "[4/5] Waiting up to ${WAIT}s for a Finder video request (play the video in WeChat yourself)..."
pick_record() {
  python3 - "$URLS_FILE" "$TARGET_EK" "$SCRIPTS" <<'PY'
import json, sys
path, target, scripts = sys.argv[1], sys.argv[2], sys.argv[3]
recs = []
try:
    for line in open(path, encoding="utf-8"):
        if line.strip():
            recs.append(json.loads(line))
except FileNotFoundError:
    pass
if target:
    recs = [r for r in recs if r.get("encfilekey", "").startswith(target)]
else:
    # Autoplay may capture other videos first; prefer a record whose seed is known locally.
    sys.path.insert(0, scripts)
    import decrypt
    known = {r["encfilekey"][:40] for r in decrypt.find_indexeddb_records()}
    matched = [r for r in recs if r.get("encfilekey", "")[:40] in known]
    if matched:
        recs = matched
if recs:
    print(json.dumps(recs[-1], ensure_ascii=False))
PY
}
REC=""
for ((i=0; i<WAIT; i++)); do
  REC="$(pick_record)"
  if [ -n "$REC" ]; then break; fi
  sleep 1
done
if [ -z "$REC" ]; then
  echo "No matching Finder 20302 request captured${TARGET_EK:+ for encfilekey prefix $TARGET_EK}. Play the video inside WeChat and retry." >&2
  exit 1
fi

URL="$(echo "$REC" | python3 -c 'import sys,json; print(json.load(sys.stdin)["url"])')"
EK="$(echo "$REC" | python3 -c 'import sys,json; print(json.load(sys.stdin)["encfilekey"])')"
echo "    Captured encfilekey: ${EK:0:40}..."

echo "[5/5] Downloading encrypted stream and decrypting..."
curl -sS -L -o "$ENC_FILE" "$URL" || exit 1
python3 "$SCRIPTS/decrypt.py" -i "$ENC_FILE" -o "$OUT" --url "$URL" || exit 1
echo "DONE: $OUT"
