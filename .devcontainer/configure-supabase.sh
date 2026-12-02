#!/usr/bin/env bash
set -euo pipefail

if [[ -z "${DATABASE_URL:-}" ]]; then
  echo "DATABASE_URL is not set. Add the Supabase PostgreSQL session-pooler URL as a Codespaces secret, then restart this Codespace."
  exit 0
fi

write_database_url() {
  local target="$1"
  umask 077
  printf 'DATABASE_URL="%s"\n' "$DATABASE_URL" > "$target"
}

write_database_url 03_SourceCode/backend/.env
write_database_url 03_SourceCode/frontend/.env
write_database_url 03_SourceCode/frontend/.env.local
