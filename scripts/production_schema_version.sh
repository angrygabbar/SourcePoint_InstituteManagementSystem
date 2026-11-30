#!/usr/bin/env bash
set -Eeuo pipefail
: "${INSTITUTE_POSTGRES_CONTAINER:?Set INSTITUTE_POSTGRES_CONTAINER}"

docker exec "$INSTITUTE_POSTGRES_CONTAINER" sh -c \
  'psql -X -U "$POSTGRES_USER" -d "$POSTGRES_DB" -Atc "SELECT version_num FROM alembic_version"'
