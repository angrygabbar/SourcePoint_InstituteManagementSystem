#!/usr/bin/env bash
# Host helper: restore a backup. Stops app services, restores, restarts.
# Usage: infrastructure/scripts/restore-from-host.sh classflow-20260101T020000Z
set -euo pipefail
NAME="${1:?backup folder name, e.g. classflow-20260101T020000Z}"
cd "$(dirname "$0")/../.."
ENV_FILE="${INSTITUTE_ENV_FILE:-.env}"
COMPOSE=(docker compose --project-name sourcepoint-institute --env-file "$ENV_FILE" -f docker-compose.prod.yml)
"${COMPOSE[@]}" stop backend worker
"${COMPOSE[@]}" exec backup /scripts/restore.sh "/backups/${NAME}" --yes
"${COMPOSE[@]}" start backend worker
