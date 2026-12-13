#!/usr/bin/env bash
# Runs the full demo in a throwaway Postgres container.
# Usage: ./run.sh
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
PORT="${PORT:-55432}"
NAME="rls-demo-$$"

cleanup() { docker rm -f "$NAME" >/dev/null 2>&1 || true; }
trap cleanup EXIT

echo "starting postgres:$PORT ..."
docker run -d --name "$NAME" -e POSTGRES_PASSWORD=postgres -p "$PORT:5432" postgres:16-alpine >/dev/null
for i in $(seq 1 40); do
  if PGPASSWORD=postgres psql -h 127.0.0.1 -p "$PORT" -U postgres -tAc 'select 1' >/dev/null 2>&1; then break; fi
  sleep 1
done

run() { PGPASSWORD=postgres psql -h 127.0.0.1 -p "$PORT" -U postgres -v ON_ERROR_STOP=0 -f "$1"; }

echo; echo "########## 1. schema + permissive policy ##########"
run "$HERE/01-schema-and-leak.sql"
echo; echo "########## 2. probe: what tenant A can see ##########"
run "$HERE/02-probe-leak.sql"
echo; echo "########## 3. apply fix ##########"
run "$HERE/03-fix.sql"
echo; echo "########## 4. verify ##########"
run "$HERE/04-verify.sql"
