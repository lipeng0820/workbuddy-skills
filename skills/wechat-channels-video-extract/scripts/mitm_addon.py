"""mitmproxy addon: capture exact Finder video CDN URLs to a JSONL file.

Run:
  FINDER_URLS_FILE=/tmp/finder_urls.jsonl mitmdump -p 9090 -s mitm_addon.py
"""
import json
import os
import time
from urllib.parse import urlparse, parse_qs

from mitmproxy import http


class FinderCapture:
    def __init__(self):
        self.out = os.environ.get("FINDER_URLS_FILE", "/tmp/finder_urls.jsonl")

    def request(self, flow: http.HTTPFlow):
        url = flow.request.pretty_url
        parsed = urlparse(url)
        if "finder.video.qq.com" not in parsed.netloc:
            return
        if "/20302/stodownload" not in parsed.path:
            return
        qs = parse_qs(parsed.query)
        encfilekey = (qs.get("encfilekey") or [""])[0]
        record = {
            "ts": time.time(),
            "url": url,
            "encfilekey": encfilekey,
            "method": flow.request.method,
        }
        with open(self.out, "a", encoding="utf-8") as f:
            f.write(json.dumps(record, ensure_ascii=False) + "\n")
        print("[finder-capture] captured", encfilekey[:40], flush=True)


addons = [FinderCapture()]
