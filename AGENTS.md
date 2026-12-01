# Safra - AI Agent Instructions

## Before coding
1. Read docs/SAFRA_MASTER_CONTEXT.md.
2. Read docs/DECISION_REGISTER.md.
3. Read docs/ARCHITECTURE.md.
4. Read .github/copilot-instructions.md.
5. Inspect existing implementation before creating files.

## Project architecture
- Mobile: Flutter / Dart.
- Backend: FastAPI / Python.
- Database: PostgreSQL on Neon.
- ORM: SQLAlchemy.
- Migrations: Alembic.
- Mobile state management: Riverpod.
- Navigation: GoRouter.
- HTTP: Dio.

## Development rules
- Follow existing project conventions.
- Do not duplicate existing functionality.
- Do not modify unrelated features.
- Do not invent API endpoints or database fields.
- Never connect Flutter directly to PostgreSQL.
- Backend owns business logic and authorization.
- Follow the existing design system.
- Write tests for new functionality.
- Run relevant tests, formatters and analyzers.

## Current implementation responsibilities
The developer is working on:
1. Loading feature: frontend and backend.
2. Agency feature: frontend and backend.

Implement these features without breaking existing traveler functionality.

## AI workflow
Before implementation:
1. Inspect relevant files.
2. Explain existing architecture.
3. Identify missing components.
4. Propose implementation plan.
5. Wait for approval before large architectural changes.

After implementation:
1. Explain changed files.
2. Report tests and commands executed.
3. Report remaining work.
