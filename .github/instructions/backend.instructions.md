---
applyTo: "backend/**/*.py"
---
# FastAPI-specific instructions

- Follow `backend/BACKEND_GUIDE.md`, `docs/API_CONTRACT.md`, and `docs/DATABASE_ARCHITECTURE_MVP.md`.
- Keep routers thin; put business rules in services and data access in repositories.
- Validate account type, account status, resource ownership and participant visibility for every protected route.
- Use SQLAlchemy 2.x and Pydantic 2.x consistently after project bootstrap.
- Use explicit transaction boundaries for reservations, status transitions and announcements.
- Capacity checks lock the trip row and count confirmed seats inside the transaction.
- Published form versions are immutable; reservation answers refer to exact version/field IDs.
- Persist PostgreSQL in-app notifications transactionally; an asynchronous FCM worker retries delivery and removes invalid tokens without rolling back in-app rows. Use existing notification fields only; do not add worker schema columns.
- Use Cloudinary with FastAPI-signed uploads; keep the secret backend-only, reuse `file_assets.object_key` as the public ID, and keep trip images public versus reservation attachments private.
- Do not add payment, marketplace, seller, QR, subscription, promotion or other future modules to MVP.
- Do not store binary file content in PostgreSQL.
- Use environment configuration, structured safe logs and tests; never log credentials or personal documents.
