#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/common.sh"
take_lock
load_release state/current || { echo "No valid current release"; exit 2; }
current_image="${RELEASE[0]}"; current_sha="${RELEASE[1]}"
load_release state/previous || { echo "No previous release"; exit 2; }
previous_image="${RELEASE[0]}"; previous_sha="${RELEASE[1]}"
if restore_app "$previous_image" "$previous_sha"; then
  write_release state/current "$previous_image" "$previous_sha"
  write_release state/previous "$current_image" "$current_sha"
  echo "Manual rollback PASS: $previous_sha"
  exit 0
fi
echo "Manual rollback failed; attempting to restore current"
if restore_app "$current_image" "$current_sha"; then exit 1; fi
echo "Recovery failed; inspect staging"
exit 4
