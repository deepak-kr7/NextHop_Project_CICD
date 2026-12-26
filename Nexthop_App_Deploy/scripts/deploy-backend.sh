#!/usr/bin/env bash
# Runs inside vm-backend-<env> via `az vm run-command invoke`
# Arguments:
#   $1 = PG_HOST (e.g. pg-nexthop-dev-new.postgres.database.azure.com)
#   $2 = PG_USER (e.g. pgadmin)
#   $3 = PG_PASS (raw password from Key Vault)
#   $4 = PG_DB   (e.g. appdb)
#   $5 = DB_REPO_URL
#   $6 = BACKEND_REPO_URL
set -euo pipefail

PG_HOST="$1"
PG_USER="$2"
PG_PASS_HEX="$3"
PG_DB="$4"
DB_REPO_URL="$5"
BACKEND_REPO_URL="$6"

export DEBIAN_FRONTEND=noninteractive

# 1. Install Docker, git, postgresql-client, python3 if missing
if ! command -v docker >/dev/null 2>&1; then
  apt-get update -y
  apt-get install -y docker.io git postgresql-client python3
  systemctl enable --now docker
else
  command -v psql >/dev/null 2>&1 || (apt-get update -y && apt-get install -y postgresql-client)
  command -v git  >/dev/null 2>&1 || (apt-get update -y && apt-get install -y git)
fi

PG_PASS="$(python3 -c 'import sys; print(bytes.fromhex(sys.argv[1]).decode(), end="")' "$PG_PASS_HEX")"

mkdir -p /opt/nextops
cd /opt/nextops

# 2. Clone/Update Database Repo & Apply SQL Schema (idempotent)
if [ -d nextops-database/.git ]; then
  git -C nextops-database pull --ff-only
else
  rm -rf nextops-database
  git clone --depth 1 "$DB_REPO_URL" nextops-database
fi

export PGPASSWORD="$PG_PASS"
export PGSSLMODE="require"
# PostgreSQL 16 has gen_random_uuid() built-in; Azure PG blocks pgcrypto unless allow-listed, so don't fail on 01-extensions.sql
psql -h "$PG_HOST" -U "$PG_USER" -d "$PG_DB" -f /opt/nextops/nextops-database/01-extensions.sql || true
psql -h "$PG_HOST" -U "$PG_USER" -d "$PG_DB" -v ON_ERROR_STOP=1 -f /opt/nextops/nextops-database/02-telemetry.sql
unset PGPASSWORD

# 3. URL-encode password safely for DATABASE_URL
ENCODED_PASS="$(python3 -c 'import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1], safe=""))' "$PG_PASS")"
DATABASE_URL="postgresql://${PG_USER}:${ENCODED_PASS}@${PG_HOST}:5432/${PG_DB}?sslmode=require"

# 4. Clone/Update Backend Repo & Build/Run Docker Container
if [ -d nextops-query-service/.git ]; then
  git -C nextops-query-service pull --ff-only
else
  rm -rf nextops-query-service
  git clone --depth 1 "$BACKEND_REPO_URL" nextops-query-service
fi

cd /opt/nextops/nextops-query-service
docker build -t nextops-query-service:latest .

# Stop any host uvicorn process occupying port 8000 (if previously started manually)
pkill -f "uvicorn main:app" || true

# Replace running container
docker rm -f nextops-query-service || true
docker run -d \
  --name nextops-query-service \
  --restart unless-stopped \
  -p 8000:8000 \
  -e DATABASE_URL="$DATABASE_URL" \
  -e PORT=8000 \
  nextops-query-service:latest

# Local smoke check
sleep 3
curl -fsS http://127.0.0.1:8000/
echo ""
echo "Backend Docker container deployed successfully."
