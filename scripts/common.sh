#!/usr/bin/env bash
# Shared deployment operations; only executed on the staging host.
APP_DIR="${APP_DIR:-/opt/it-inventory}"
cd "$APP_DIR"
umask 077
mkdir -p state
EXPECTED_REPOSITORY=$(<image-repository)
[[ "$EXPECTED_REPOSITORY" =~ ^ghcr\.io/[a-z0-9_-]+/[a-z0-9._-]+$ ]] || exit 2

valid_release() {
  local image="$1" sha="$2" digest
  [[ "$image" == "$EXPECTED_REPOSITORY"@sha256:* ]] || return 1
  digest=${image#"$EXPECTED_REPOSITORY"@sha256:}
  [[ "$digest" =~ ^[a-f0-9]{64}$ && "$sha" =~ ^[a-f0-9]{40}$ ]]
}

take_lock() {
  exec 9>state/deploy.lock
  flock -n 9 || { echo "Deployment already running"; exit 3; }
}
load_release() {
  local path="$1"
  [[ -f "$path" ]] || return 1
  mapfile -t RELEASE < "$path"
  [[ "${#RELEASE[@]}" == 2 ]] && valid_release "${RELEASE[0]}" "${RELEASE[1]}"
}
write_release() {
  local destination="$1" tmp
  tmp=$(mktemp state/.release.XXXXXX)
  printf '%s\n%s\n' "$2" "$3" > "$tmp"
  mv -f "$tmp" "$destination"
}
compose() {
  local image="$1" database_host="$2"
  shift 2
  IMAGE_REF="$image" APP_DATABASE_HOST="$database_host" \
      docker compose --env-file .env -f compose.staging.yaml "$@"
}
start_database() {
  compose "$1" db up -d --wait --wait-timeout 90 db
}
replace_app() {
  local image="$1" host="$2"
  compose "$image" "$host" up -d --no-deps --force-recreate --pull never app
}
restore_app() {
  local image="$1" sha="$2"
  docker image inspect "$image" >/dev/null 2>&1 || docker pull "$image" || return 1
  replace_app "$image" db || return 1
  scripts/smoke-test.sh "$sha"
}
