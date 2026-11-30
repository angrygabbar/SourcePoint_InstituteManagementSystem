#!/usr/bin/env bash
set -Eeuo pipefail

expected=(
  sourcepoint-institute_postgres_data
  sourcepoint-institute_redis_data
  sourcepoint-institute_minio_data
  sourcepoint-institute_backup_data
)
for volume in "${expected[@]}"; do
  docker volume inspect "$volume" >/dev/null || {
    echo "Required existing Institute data volume is missing: $volume" >&2
    exit 1
  }
done

docker network inspect sourcepoint_modules >/dev/null || {
  echo "SourcePoint module network is unavailable." >&2
  exit 1
}

containers=(
  sourcepoint-institute-postgres-1
  sourcepoint-institute-redis-1
  sourcepoint-institute-minio-1
  sourcepoint-institute-backend-1
  sourcepoint-institute-frontend-1
  sourcepoint-institute-worker-1
  sourcepoint-institute-backup-1
)
for container in "${containers[@]}"; do
  docker inspect "$container" >/dev/null || {
    echo "Required existing Institute container is missing: $container" >&2
    exit 1
  }
  state="$(docker inspect -f '{{.State.Status}}|{{if .State.Health}}{{.State.Health.Status}}{{else}}unconfigured{{end}}' "$container")"
  expected_health=healthy
  case "$container" in
    *worker-1|*backup-1) expected_health=unconfigured ;;
  esac
  if [[ "$state" != "running|$expected_health" ]]; then
    echo "Existing Institute container is not ready: $container ($state)" >&2
    exit 1
  fi
done

for pair in \
  'sourcepoint-institute-postgres-1:/var/lib/postgresql/data:sourcepoint-institute_postgres_data' \
  'sourcepoint-institute-redis-1:/data:sourcepoint-institute_redis_data' \
  'sourcepoint-institute-minio-1:/data:sourcepoint-institute_minio_data' \
  'sourcepoint-institute-backup-1:/backups:sourcepoint-institute_backup_data'; do
  IFS=: read -r container destination expected_volume <<<"$pair"
  mounts="$(docker inspect -f '{{range .Mounts}}{{.Name}}:{{.Destination}}{{println}}{{end}}' "$container")"
  actual_volume="$(printf '%s\n' "$mounts" | awk -F: -v path="$destination" '$2 == path {print $1}')"
  if [[ "$actual_volume" != "$expected_volume" ]]; then
    echo "Production volume mapping differs for $container:$destination." >&2
    exit 1
  fi
done

echo "Existing Institute containers, volumes, and SourcePoint network are verified."
