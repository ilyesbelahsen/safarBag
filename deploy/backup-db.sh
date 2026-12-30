#!/usr/bin/env bash
set -euo pipefail

deploy_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd -- "$deploy_dir/.." && pwd)"
env_file="$deploy_dir/.env.production"
compose_file="$deploy_dir/compose.production.yaml"
backup_dir="${1:-$deploy_dir/backups}"

if [[ ! -f "$env_file" ]]; then
  echo "Missing $env_file; copy .env.production.example and configure it first." >&2
  exit 1
fi

mkdir -p "$backup_dir"
chmod 700 "$backup_dir"
umask 077
timestamp="$(date -u +%Y%m%dT%H%M%SZ)"
target="$backup_dir/safarbag-$timestamp.dump"
temporary="$target.partial"
trap 'rm -f "$temporary"' EXIT

cd "$repo_root"
docker compose --env-file "$env_file" -f "$compose_file" exec -T postgres \
  sh -ec 'pg_dump --format=custom --no-owner --username="$POSTGRES_USER" "$POSTGRES_DB"' \
  >"$temporary"
test -s "$temporary"
mv "$temporary" "$target"
trap - EXIT
chmod 600 "$target"
echo "Database backup written to $target"
