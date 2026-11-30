#!/usr/bin/env bash
# Host helper: trigger an immediate backup using the production stack's backup service.
set -euo pipefail
cd "$(dirname "$0")/../.."
ENV_FILE="${INSTITUTE_ENV_FILE:-.env}"
docker compose --project-name sourcepoint-institute --env-file "$ENV_FILE" \
  -f docker-compose.prod.yml exec backup /scripts/backup.sh
