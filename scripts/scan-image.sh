#!/usr/bin/env bash
set -euo pipefail
image="${1:?image required}"
# Scanner version and digest resolved from its published registry manifest.
scanner="${TRIVY_IMAGE:-aquasec/trivy:0.77.0@sha256:6c905f47039ccead7e05e9c452b9a880e02d5a410d7eb6b70fa71fd9f7f54a36}"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
chmod 755 "$work"
docker save -o "$work/candidate.tar" "$image"
chmod 644 "$work/candidate.tar"
mkdir "$work/cache"
chmod 777 "$work/cache" # isolated ephemeral runner cache only
# Report all HIGH/CRITICAL, then block fixable HIGH/CRITICAL.
docker run --rm --user "$(id -u):$(id -g)" -v "$work/candidate.tar:/scan/candidate.tar:ro" -v "$work/cache:/cache" "$scanner" --cache-dir /cache image \
  --scanners vuln --severity HIGH,CRITICAL --exit-code 0 --input /scan/candidate.tar
docker run --rm --user "$(id -u):$(id -g)" -v "$work/candidate.tar:/scan/candidate.tar:ro" -v "$work/cache:/cache" "$scanner" --cache-dir /cache image \
  --scanners vuln --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 \
  --input /scan/candidate.tar
