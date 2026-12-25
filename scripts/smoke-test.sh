#!/usr/bin/env bash
set -euo pipefail
EXPECTED_SHA="${1:-}"
BASE_URL="${BASE_URL:-http://127.0.0.1:8000}"
[[ -z "$EXPECTED_SHA" || "$EXPECTED_SHA" =~ ^[a-f0-9]{40}$ ]] || exit 2
for attempt in $(seq 1 12); do
  if python3 - "$BASE_URL" "$EXPECTED_SHA" <<'PYTHON'
import json
import sys
import urllib.request
base, expected = sys.argv[1:]
def get(path):
    with urllib.request.urlopen(base + path, timeout=4) as response:
        return json.load(response)
try:
    health = get("/health")
    assets = get("/assets")
    version = get("/version")
    assert health["status"] == "healthy"
    assert isinstance(assets, list) and len(assets) > 0
    assert not expected or version["commit"] == expected
except Exception:
    sys.exit(1)
print("Smoke test PASS; version=" + version["version"] + " commit=" + version["commit"])
PYTHON
  then
    exit 0
  fi
  echo "Readiness attempt $attempt/12"
  if [[ "$attempt" -lt 12 ]]; then sleep 5; fi
done
echo "Smoke test FAIL"
exit 1
