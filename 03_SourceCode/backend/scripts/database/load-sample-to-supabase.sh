#!/usr/bin/env bash
set -euo pipefail

if [[ -z "${DATABASE_URL:-}" ]]; then
  echo "Set the Supabase PostgreSQL session-pooler URI in DATABASE_URL first." >&2
  exit 1
fi
repo_root="$(git rev-parse --show-toplevel)"
if ! command -v pgloader >/dev/null 2>&1; then
  echo "pgloader is required. Install it with: sudo apt-get update && sudo apt-get install -y pgloader" >&2
  exit 1
fi
if ! command -v psql >/dev/null 2>&1; then
  echo "psql is required. Install it with: sudo apt-get update && sudo apt-get install -y postgresql-client" >&2
  exit 1
fi

load_file="$(mktemp "${TMPDIR:-/tmp}/ctdt-pgloader.XXXXXX.load")"
umask 077
trap 'rm -f "$load_file"' EXIT

cat > "$load_file" <<EOF
LOAD DATABASE
     FROM mysql://ctdt_dev:codespaces_dev_only@${SOURCE_DB_HOST:-db}:${SOURCE_DB_PORT:-3306}/${SOURCE_DB_DATABASE:-ctdt_management}
     INTO ${DATABASE_URL}

 WITH include no drop, create tables, create indexes, reset sequences,
      foreign keys, downcase identifiers, uniquify index names
;
EOF

pgloader "$load_file"
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f "$repo_root/supabase/migrations/20261202000000_mysql_objects.sql"
