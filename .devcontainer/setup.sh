#!/usr/bin/env bash
set -euo pipefail

(cd 03_SourceCode/backend && npm ci)
(cd 03_SourceCode/frontend && npm ci && DATABASE_URL="${DATABASE_URL:-postgresql://postgres:postgres@127.0.0.1:5432/ctdt_management}" npx prisma generate)
