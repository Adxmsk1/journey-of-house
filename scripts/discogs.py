# small discogs api client: caches every response to data/raw/cache, keeps under the rate limit and retries.
# works without a token (25 requests a minute). set DISCOGS_TOKEN to get 60 a minute.

import hashlib
import json
import os
import time
from pathlib import Path

import requests

API = "https://api.discogs.com"
CACHE = Path("data/raw/cache")
TOKEN = os.environ.get("DISCOGS_TOKEN")
HEADERS = {"User-Agent": "JourneyOfHouse/1.0 +https://github.com/Adxmsk1"}
if TOKEN:
    HEADERS["Authorization"] = f"Discogs token={TOKEN}"
GAP = 1.05 if TOKEN else 2.45  # seconds between requests

_last = 0.0


def _cache_path(path: str, params: dict) -> Path:
    key = path + "?" + "&".join(f"{k}={params[k]}" for k in sorted(params))
    return CACHE / (hashlib.sha1(key.encode()).hexdigest() + ".json")


def get(path: str, **params) -> dict:
    global _last
    f = _cache_path(path, params)
    if f.exists():
        return json.loads(f.read_text())
    for attempt in range(8):
        time.sleep(max(0.0, GAP - (time.time() - _last)))
        _last = time.time()
        try:
            r = requests.get(f"{API}/{path}", params=params, headers=HEADERS, timeout=40)
        except requests.RequestException:
            time.sleep(5 * (attempt + 1))
            continue
        if r.status_code == 429 or r.status_code >= 500:
            time.sleep(int(r.headers.get("Retry-After", 0)) or 15 * (attempt + 1))
            continue
        if r.status_code == 404:
            data = {"missing": True}
        else:
            r.raise_for_status()
            data = r.json()
        CACHE.mkdir(parents=True, exist_ok=True)
        f.write_text(json.dumps(data))
        return data
    raise RuntimeError(f"gave up on {path} {params}")


def pages(path: str, key: str, **params):
    # yields every item across the pages of a paged endpoint (search pages stop at 100)
    page = 1
    while True:
        data = get(path, page=page, per_page=100, **params)
        if data.get("missing") or "pagination" not in data:
            return
        yield from data.get(key, [])
        if page >= min(data["pagination"]["pages"], 100):
            return
        page += 1


def count(**params) -> int:
    # how many releases match a search, from one request
    data = get("database/search", type="release", per_page=1, **params)
    return int(data.get("pagination", {}).get("items", 0))
