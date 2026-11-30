#!/usr/bin/env bash
set -Eeuo pipefail

: "${SOURCEPOINT_ENV_FILE:?Set SOURCEPOINT_ENV_FILE to the SourcePoint .env path}"
: "${INSTITUTE_ENV_FILE:?Set INSTITUTE_ENV_FILE to the protected Institute .env path}"

python3 - "$SOURCEPOINT_ENV_FILE" "$INSTITUTE_ENV_FILE" <<'PY'
from pathlib import Path
import os
import sys


def read_env(path: Path) -> dict[str, str]:
    values = {}
    for line in path.read_text().splitlines():
        stripped = line.strip()
        if not stripped or stripped.startswith('#') or '=' not in stripped:
            continue
        key, value = stripped.split('=', 1)
        values[key] = value.strip().strip('"').strip("'")
    return values


sourcepoint_path, institute_path = map(Path, sys.argv[1:3])
if not sourcepoint_path.is_file() or not institute_path.is_file():
    raise SystemExit('Protected SourcePoint or Institute configuration file is missing.')

sourcepoint = read_env(sourcepoint_path)
institute = read_env(institute_path)
sso_secret = sourcepoint.get('INSTITUTE_SSO_SECRET', '')
if len(sso_secret.encode()) < 32:
    raise SystemExit('SourcePoint Institute SSO secret is not configured securely.')
if institute.get('SOURCEPOINT_SSO_SECRET') != sso_secret:
    raise SystemExit('Institute SSO configuration does not match SourcePoint; deployment stopped.')

required = (
    'POSTGRES_DB', 'POSTGRES_USER', 'POSTGRES_PASSWORD', 'SECRET_KEY', 'ENCRYPTION_KEY',
    'REDIS_PASSWORD', 'MINIO_ROOT_USER', 'MINIO_ROOT_PASSWORD',
    'BACKUP_ENCRYPTION_PASSPHRASE', 'PUBLIC_BASE_URL',
)
missing = [key for key in required if not institute.get(key)]
if missing:
    raise SystemExit('Required Institute production settings are missing: ' + ', '.join(missing))
if institute['POSTGRES_DB'] != 'sourcepoint_institute' or institute['POSTGRES_USER'] != 'sourcepoint_institute':
    raise SystemExit('Institute database identity differs from the existing production instance.')

os.chmod(sourcepoint_path, 0o600)
os.chmod(institute_path, 0o600)
print('Protected Institute configuration and SourcePoint SSO pairing verified.')
PY
