# Neon PostgreSQL Setup for Safra

## Environments

Use isolated database environments:

- Local development: in the same Neon DB

- Production: dedicated Neon production branch/project with restricted credentials.


## Connection flow

`Flutter -> HTTPS FastAPI -> Neon PostgreSQL`

The Flutter app never receives the Neon connection string. Only the backend runtime receives `DATABASE_URL` through environment secrets.

## Pooling

Neon offers pooled connection strings using its PgBouncer pooler endpoint. For a request-driven FastAPI deployment, evaluate the pooled connection string and conservative SQLAlchemy pool settings. Keep the unpooled/direct URL available only where tooling/migration workflows require it. Confirm the exact driver and Alembic behavior with the current Neon docs and a staging test before choosing final settings.


## Migration workflow

1. Write/review Alembic migration locally.
2. 
3. Test upgrade from previous migration revision.
4. Run integration tests.
5. Apply to staging branch.
6. Smoke-test API and reservation transaction behavior.
7. Apply to production through a controlled deployment step.

Do not run `Base.metadata.create_all()` automatically in production. Do not paste unreviewed SQL into Neon Console as the permanent schema process.

## Backups and data

Configure appropriate backup/restore practices for the selected Neon plan and operating model. Use synthetic data in non-production environments. Never copy real traveler documents into development branches.

Cloudinary stores binary files; PostgreSQL stores file metadata and the Cloudinary public ID in `file_assets.object_key`. Neon credentials remain backend-only, and Cloudinary credentials are also backend-only.
