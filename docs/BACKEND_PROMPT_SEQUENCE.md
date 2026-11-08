# Safra Backend MVP — Copilot Prompt Sequence

For Team Member 1 / backend work. Use one prompt at a time after reading `SAFRA_MASTER_CONTEXT.md`, `DATABASE_ARCHITECTURE_MVP.md`, `API_CONTRACT.md` and `BACKEND_GUIDE.md`.

1. Audit backend repo and propose a scoped FastAPI architecture. Do not code until approved.
2. Bootstrap FastAPI, settings, logging, error envelope, dependency injection and health check.
3. Configure SQLAlchemy 2.x sessions/models and Alembic. Translate `schema_mvp.sql` into migrations; test from empty PostgreSQL.
4. Implement auth: registration, login, password hash, refresh session rotation, logout and role loading.
5. Implement traveler/agency profiles and manual agency verification status field; no documents/OCR.
6. Implement trip CRUD/publication and public search/filter. Only published trips public.
7. Implement versioned dynamic registration-form CRUD, preview and publish. Keep published version immutable.
8. Implement secure Cloudinary file upload metadata and adapter behind an interface. Use FastAPI-signed uploads, keep the API secret backend-only, reuse `file_assets.object_key` for the Cloudinary public ID, and separate public trip images from private reservation attachments.
9. Implement reservation submission (idempotency, participant rows, answers/files, initial history, agency notification) as one transaction.
10. Implement agency approve/reject/waitlist with row lock and capacity test; implement traveler withdrawal/cancel and notifications.
11. Implement announcement publication/read access (confirmed participants only), notification inbox and FCM device token registration.
12. Implement FCM asynchronous delivery/retry without putting sensitive data in push payloads.
13. Add unit/integration tests, permission tests and concurrency tests; review OpenAPI against `API_CONTRACT.md`.
14. Deploy migrations and API to staging; document configuration and operational rollback.

## Backend task template

```text
Read SAFRA_MASTER_CONTEXT.md, DECISION_REGISTER.md, DATABASE_ARCHITECTURE_MVP.md, API_CONTRACT.md and BACKEND_GUIDE.md.
Implement only [one backend domain/task].
Before editing, inspect the repo and propose the smallest plan.
Use FastAPI routers -> Pydantic schemas -> services -> repositories -> SQLAlchemy.
Enforce role, ownership, validation and transaction rules server-side.
Do not implement any post-MVP feature.
Add tests, run the relevant checks, and report exact files/commands/results.
```

Never ask Copilot to generate all backend domains in one request. Reservation concurrency and authorization deserve manual review by Team Member 1.
