# SourcePoint integration

SourcePoint remains the public application shell and identity provider. The Institute Management
System is deployed independently from this repository, but its URL and authentication contract stay
stable:

- `https://<SourcePoint host>/institute/` is proxied to `institute-frontend:3000`.
- `https://<SourcePoint host>/institute-api/` is proxied to `institute-backend:8000`.
- SourcePoint checks that the signed-in account is active, approved, and in an allowed role before
  proxying module requests. It exchanges a short-lived signed token for module sign-in.
- `INSTITUTE_SSO_SECRET` in SourcePoint's protected `.env` must match `SOURCEPOINT_SSO_SECRET` in
  the protected Institute `.env`. The production workflow checks this pair without logging either
  value.
- The frontend refresh-cookie path and API base are compiled as `/institute-api/api/v1` and
  `/institute-api/api/v1/auth`.

## Production data boundary

The module keeps its own PostgreSQL, Redis, Silo object storage, and encrypted backup service. It
does not use SourcePoint's database. Production project name `sourcepoint-institute` and these named
volumes are part of the data-preservation contract:

- `sourcepoint-institute_postgres_data`
- `sourcepoint-institute_redis_data`
- `sourcepoint-institute_minio_data`
- `sourcepoint-institute_backup_data`

The deployment workflow requires those volumes and the `sourcepoint_modules` Docker network to
exist. It runs database and object-store backup before migrations, then updates only the application
services with `--no-deps`. It never removes the project or volumes. Do not run `docker compose down
-v` in production.

The dedicated repository is a source-code move of the current integrated module. Existing production
records and uploaded files remain in the current named volumes; deployment does not import or
reinitialize them. New/empty installations are separate and must follow the first-institute setup in
the deployment guide.

## Independent releases

The repository builds and publishes separate backend, frontend, and backup images. The API and
worker share the backend image. A manual deployment selects a commit-addressed image tag and
serializes with operations and backup workflows. SourcePoint's own deployment workflow no longer
builds or restarts these Institute services; it only owns the SourcePoint gateway and identity
application.
