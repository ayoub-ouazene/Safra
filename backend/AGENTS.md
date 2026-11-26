# Safra Backend - FastAPI Instructions

## Read first
- ../AGENTS.md
- ../docs/SAFRA_MASTER_CONTEXT.md
- ../docs/API_CONTRACT.md
- ../docs/DATABASE_ARCHITECTURE_MVP.md
- BACKEND_GUIDE.md
- ../database/schema_mvp.sql

## Architecture
Use the existing modular FastAPI architecture.

Separate responsibilities into:
- router.py: HTTP endpoints.
- schemas.py: Pydantic request/response schemas.
- service.py: business logic.
- repositories: database access where appropriate.
- SQLAlchemy models: database mappings.

Inspect existing modules before introducing new ones.

## Existing modules
- auth
- announcements
- files
- forms
- notifications
- profiles
- reservations
- trips

Do not create duplicate modules or endpoints.

## Database
- PostgreSQL through SQLAlchemy.
- Use Alembic for schema changes.
- Never use automatic production table creation.
- Follow existing UUID and timestamp conventions.
- Respect database constraints.
- Add migrations when schema changes are necessary.

## Security
- Validate authentication and account type.
- Validate resource ownership.
- Never trust client-supplied prices, roles or reservation statuses.
- Keep secrets in environment variables.
- Never expose private uploaded files without authorization.

## Quality
- Keep routers thin.
- Use transactions for multi-step business operations.
- Add unit and integration tests.
- Follow existing error handling.
- Run Ruff, formatting and pytest.
- Never claim tests passed without running them.
