#!/usr/bin/env bash
set -euo pipefail

if [[ -z "${DATABASE_URL:-}" ]]; then
  echo "Set the Supabase PostgreSQL session-pooler URI in DATABASE_URL first." >&2
  exit 1
fi
repo_root="$(git rev-parse --show-toplevel)"
cast_rules_file="$repo_root/03_SourceCode/backend/scripts/database/mysql-pgloader-casts.load"
if ! command -v pgloader >/dev/null 2>&1; then
  echo "pgloader is required. Install it with: sudo apt-get update && sudo apt-get install -y pgloader" >&2
  exit 1
fi
if ! command -v psql >/dev/null 2>&1; then
  echo "psql is required. Install it with: sudo apt-get update && sudo apt-get install -y postgresql-client" >&2
  exit 1
fi
if [[ ! -s "$cast_rules_file" ]]; then
  echo "Missing pgloader cast rules. Regenerate them with: node scripts/database/convert-mysql-objects.cjs" >&2
  exit 1
fi

load_file="$(mktemp "${TMPDIR:-/tmp}/ctdt-pgloader.XXXXXX.load")"
loader_log="$(mktemp "${TMPDIR:-/tmp}/ctdt-pgloader.XXXXXX.log")"
cast_rules="$(cat "$cast_rules_file")"
umask 077
trap 'rm -f "$load_file" "$loader_log"' EXIT

cat > "$load_file" <<EOF
LOAD DATABASE
     FROM mysql://ctdt_dev:codespaces_dev_only@${SOURCE_DB_HOST:-db}:${SOURCE_DB_PORT:-3306}/${SOURCE_DB_DATABASE:-ctdt_management}
     INTO ${DATABASE_URL}

 WITH include no drop, create tables, reset sequences,
      downcase identifiers, uniquify index names
 CAST type datetime to timestamptz drop default,
      type timestamp to timestamptz drop default,
      $cast_rules
 ALTER SCHEMA '${SOURCE_DB_DATABASE:-ctdt_management}' RENAME TO 'public'
;
EOF

if ! pgloader "$load_file" >"$loader_log" 2>&1; then
  cat "$loader_log"
  exit 1
fi
cat "$loader_log"
if grep -Eq '(^|[[:space:]])(FATAL|KABOOM!)|ERROR Database error' "$loader_log"; then
  echo "pgloader reported migration errors; stopping before installing PostgreSQL objects." >&2
  exit 1
fi
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f "$repo_root/supabase/migrations/20261202000000_mysql_objects.sql"
