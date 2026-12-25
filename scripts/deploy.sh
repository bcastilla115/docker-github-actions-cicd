#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/common.sh"
IMAGE="${1:-}"
SHA="${2:-}"
FAULT="${3:-false}"
valid_release "$IMAGE" "$SHA" || { echo "Invalid image or commit"; exit 2; }
[[ "$FAULT" == true || "$FAULT" == false ]] || exit 2
take_lock
old_image=""; old_sha=""
if [[ -e state/current ]]; then
  load_release state/current || { echo "Invalid current release state"; exit 2; }
  old_image="${RELEASE[0]}"; old_sha="${RELEASE[1]}"
fi
# Download and initialize the database before replacing the existing API.
docker pull "$IMAGE"
start_database "$IMAGE"
host=db
[[ "$FAULT" == false ]] || host=invalid-host
if replace_app "$IMAGE" "$host" && scripts/smoke-test.sh "$SHA"; then
  if [[ -n "$old_image" && "$old_image" != "$IMAGE" ]]; then
    write_release state/previous "$old_image" "$old_sha"
  fi
  write_release state/current "$IMAGE" "$SHA"
  echo "Deploy PASS: $SHA"
  exit 0
fi
echo "Candidate failed; attempting recovery"
if [[ -z "$old_image" ]]; then
  compose "$IMAGE" db stop app || true
  echo "First deployment failed; no previous release"
  exit 1
fi
if restore_app "$old_image" "$old_sha"; then
  echo "Rollback PASS: $old_sha; deployment remains failed"
  exit 1
fi
echo "Rollback FAIL: inspect staging before another deployment"
exit 4
