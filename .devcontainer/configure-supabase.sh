#!/usr/bin/env bash
set -euo pipefail

if [[ -z "${DATABASE_URL:-}" ]]; then
  echo "DATABASE_URL is not set. Add the Supabase PostgreSQL session-pooler URL as a Codespaces secret, then restart this Codespace."
else
  umask 077
  printf 'DATABASE_URL="%s"\n' "$DATABASE_URL" > 03_SourceCode/backend/.env
  chmod 600 03_SourceCode/backend/.env
fi

trusted_origins="${TRUSTED_ORIGINS:-}"
if [[ -z "$trusted_origins" && -n "${CODESPACE_NAME:-}" ]]; then
  if [[ ! "$CODESPACE_NAME" =~ ^[a-z0-9-]+$ ]]; then
    echo "CODESPACE_NAME contains unexpected characters; set TRUSTED_ORIGINS explicitly."
    exit 1
  fi
  trusted_origins="https://${CODESPACE_NAME}-3000.app.github.dev"
fi

if [[ -n "${CODESPACE_NAME:-}" ]]; then
  case ",$trusted_origins," in
    *,http://localhost:3000,*) ;;
    *) trusted_origins="${trusted_origins:+$trusted_origins,}http://localhost:3000" ;;
  esac
fi

if [[ -n "$trusted_origins" ]]; then
  if [[ "$trusted_origins" == *$'\n'* ||
    "$trusted_origins" == *$'\r'* ||
    "$trusted_origins" == *'"'* ]]; then
    echo "TRUSTED_ORIGINS must be a comma-separated list of origins without quotes or newlines."
    exit 1
  fi
fi

write_frontend_env() {
  local target="$1"
  local temp
  temp="$(mktemp "${target}.XXXXXX")"
  if [[ -f "$target" ]]; then
    while IFS= read -r line || [[ -n "$line" ]]; do
      case "$line" in
        DATABASE_URL=*) [[ -n "${DATABASE_URL:-}" ]] && continue ;;
        TRUSTED_ORIGINS=*) [[ -n "$trusted_origins" ]] && continue ;;
      esac
      printf '%s\n' "$line" >> "$temp"
    done < "$target"
  fi
  if [[ -n "${DATABASE_URL:-}" ]]; then
    printf 'DATABASE_URL="%s"\n' "$DATABASE_URL" >> "$temp"
  fi
  if [[ -n "$trusted_origins" ]]; then
    printf 'TRUSTED_ORIGINS="%s"\n' "$trusted_origins" >> "$temp"
  fi
  chmod 600 "$temp"
  mv "$temp" "$target"
}

if [[ -n "${DATABASE_URL:-}" || -n "$trusted_origins" ]]; then
  for target in 03_SourceCode/frontend/.env 03_SourceCode/frontend/.env.local; do
    write_frontend_env "$target"
  done
fi
