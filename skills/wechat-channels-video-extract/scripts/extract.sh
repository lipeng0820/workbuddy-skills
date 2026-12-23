#!/bin/bash
# One-shot passive capture + decrypt for WeChat Channels videos.
# Does NOT touch WeChat itself; waits for WeChat's own network requests.
set -uo pipefail

SCRIPTS="$(cd "$(dirname "$0")" && pwd)"
OUT="${1:-$HOME/Desktop/finder_video.mp4}"
WAIT="${2:-45}"
PORT="${3:-9090}"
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
for ((i=0; i<WAIT; i++)); do
  if [ -s "$URLS_FILE" ]; then break; fi
  sleep 1
done
if [ ! -s "$URLS_FILE" ]; then
  echo "No Finder 20302 request captured. Play the video inside WeChat and retry." >&2
  exit 1
fi

URL="$(tail -1 "$URLS_FILE" | python3 -c 'import sys,json; print(json.load(sys.stdin)["url"])')"
EK="$(tail -1 "$URLS_FILE" | python3 -c 'import sys,json; print(json.load(sys.stdin)["encfilekey"])')"
echo "    Captured encfilekey: ${EK:0:40}..."

echo "[5/5] Downloading encrypted stream and decrypting..."
curl -sS -L -o "$ENC_FILE" "$URL" || exit 1
python3 "$SCRIPTS/decrypt.py" -i "$ENC_FILE" -o "$OUT" --url "$URL" || exit 1
echo "DONE: $OUT"
