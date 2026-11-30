#!/usr/bin/env bash
set -Eeuo pipefail
: "${INSTITUTE_BACKUP_CONTAINER:?Set INSTITUTE_BACKUP_CONTAINER}"
: "${INSTITUTE_BACKUP_HOST_DIR:?Set INSTITUTE_BACKUP_HOST_DIR}"

mkdir -p "$INSTITUTE_BACKUP_HOST_DIR"
chmod 700 "$INSTITUTE_BACKUP_HOST_DIR"

backup_log="$(docker exec "$INSTITUTE_BACKUP_CONTAINER" /scripts/backup.sh)"
printf '%s\n' "$backup_log"
backup_path="$(printf '%s\n' "$backup_log" | sed -n 's/.*backup written to \(\/backups\/classflow-[^ ]*\) (objects:.*/\1/p' | tail -1)"
if [[ -z "$backup_path" ]]; then
  echo "The Institute backup did not report a completed backup path." >&2
  exit 1
fi

docker exec "$INSTITUTE_BACKUP_CONTAINER" sh -c \
  'test -s "$1/db.dump.enc" && test -s "$1/objects.tar.gz.enc" && test -s "$1/manifest.json" && test ! -e "$1/FAILED"' \
  sh "$backup_path"

backup_name="${backup_path##*/}"
backup_copy="$INSTITUTE_BACKUP_HOST_DIR/$backup_name"
if [[ -e "$backup_copy" ]]; then
  echo "Protected backup destination already exists; refusing to overwrite it." >&2
  exit 1
fi
docker cp "$INSTITUTE_BACKUP_CONTAINER:$backup_path" "$INSTITUTE_BACKUP_HOST_DIR/"
chmod 700 "$backup_copy"
chmod 600 "$backup_copy/db.dump.enc" "$backup_copy/objects.tar.gz.enc" "$backup_copy/manifest.json"
test -s "$backup_copy/db.dump.enc"
test -s "$backup_copy/objects.tar.gz.enc"
test -s "$backup_copy/manifest.json"
echo "Encrypted database and object backup copied to protected host storage: $backup_copy"
