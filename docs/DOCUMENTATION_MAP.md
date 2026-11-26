# Safra Development Documentation Map

Use a small set of layered documents rather than pasting one enormous prompt into Copilot.

| File | Reader | Purpose |
|---|---|---|
| `docs/SAFRA_MASTER_CONTEXT.md` | Everyone / every AI agent | Product truth, roles, MVP scope, exclusions and technology |
| `docs/DECISION_REGISTER.md` | Product owner and team | Confirms what is decided, proposed or pending |
| `docs/DATABASE_ARCHITECTURE_MVP.md` | Backend/data developers | Tables, relationships, reservation rules and invariants |
| `database/schema_mvp.sql` | Backend developer | SQL blueprint for the 18 MVP tables |
| `database/SCHEMA_REVIEW.md` | Backend/test team | Database review and integration test checklist |
| `docs/FINAL_VERSION_DATA_MODEL_ROADMAP.md` | Product owner/architect | Future domains only; not an implementation schema |
| `docs/API_CONTRACT.md` | Mobile and backend developers | REST endpoints and request/response conventions |
| `docs/ARCHITECTURE.md` | Entire engineering team | Mobile/backend/cloud boundaries |
| `mobile/FLUTTER_GUIDE.md` | Flutter team | Feature-first app structure and implementation direction |
| `mobile/DESIGN_SYSTEM.md` | Flutter/design team | Exact Figma colors, typography, spacing and shape tokens |
| `mobile/LOCAL_CACHE_SCHEMA.md` | Flutter team | SQLite cache schema and offline policies |
| `mobile/TRAVELER_MVP_SCREEN_MAP.md` | Flutter team | Screen list transcribed from the design PDF |
| `backend/BACKEND_GUIDE.md` | Backend team | FastAPI layering, database, domain services and tests |
| `docs/OFFLINE_SYNC.md` | Flutter/backend | Read-only offline behavior and sync policy |
| `docs/SECURITY_TESTING.md` | Everyone | Security requirements and test baseline |
| `docs/REQUIREMENTS_TRACEABILITY.md` | QA/developers | Feature -> data/API -> UI -> test mapping |
| `docs/TEAM_WORKFLOW.md` | Whole team | Branches, reviews and definition of done |
| `docs/NEON_SETUP.md` | Backend/devops | Neon branch, pooling, migrations and secrets |
| `.github/copilot-instructions.md` | Copilot | Global rules automatically available in repo |
| `.github/instructions/*.instructions.md` | Copilot | Flutter/backend/database-specific rules |
| `.github/prompts/*.prompt.md` | Copilot + developer | Small reusable, sequential implementation tasks |
 
## Recommended Copilot context per task

Do not attach all docs every time. For a traveler Explore UI task, use master context + Flutter guide + design system + screen map + prompt file. For database work, use master context + database architecture + SQL blueprint + schema review + database instructions. This keeps context focused and reduces contradictions.
