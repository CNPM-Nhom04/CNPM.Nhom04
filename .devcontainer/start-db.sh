#!/usr/bin/env bash
set -euo pipefail

cd 03_SourceCode/backend
npm run db:bootstrap:sample-source -- --if-empty
