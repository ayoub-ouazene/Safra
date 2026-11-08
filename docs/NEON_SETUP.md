# Neon PostgreSQL Setup for Safra

## Environments

Use isolated database environments:

- Local development: local PostgreSQL container or a dedicated Neon development branch.
- Shared staging: separate Neon branch/project with synthetic test data.
- Production: dedicated Neon production branch/project with restricted credentials.

Do not let every developer use the same production credentials. Use separate database roles/credentials with the minimum privileges required.

## Connection flow

`Flutter -> HTTPS FastAPI -> Neon PostgreSQL`

The Flutter app never receives the Neon connection string. Only the backend runtime receives `DATABASE_URL` through environment secrets.

## Pooling

Neon offers pooled connection strings using its PgBouncer pooler endpoint. For a request-driven FastAPI deployment, evaluate the pooled connection string and conservative SQLAlchemy pool settings. Keep the unpooled/direct URL available only where tooling/migration workflows require it. Confirm the exact driver and Alembic behavior with the current Neon docs and a staging test before choosing final settings.

Neon also supports branching for development workflows; use a dev/staging branch so schema experiments do not affect production.

## Migration workflow

1. Write/review Alembic migration locally.
2. Test upgrade from an empty PostgreSQL database.
3. Test upgrade from previous migration revision.
4. Run integration tests.
5. Apply to staging branch.
6. Smoke-test API and reservation transaction behavior.
7. Apply to production through a controlled deployment step.

Do not run `Base.metadata.create_all()` automatically in production. Do not paste unreviewed SQL into Neon Console as the permanent schema process.

## Backups and data

Configure appropriate backup/restore practices for the selected Neon plan and operating model. Use synthetic data in non-production environments. Never copy real traveler documents into development branches.

Cloudinary stores binary files; PostgreSQL stores file metadata and the Cloudinary public ID in `file_assets.object_key`. Neon credentials remain backend-only, and Cloudinary credentials are also backend-only.
