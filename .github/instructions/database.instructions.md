---
applyTo: "database/**/*.{sql,md}"
---
# Database-specific instructions

- MVP reference schema is `database/schema_mvp.sql`; expected table count is 18.
- Read `docs/DATABASE_ARCHITECTURE_MVP.md` and `database/SCHEMA_REVIEW.md` before changes.
- Use UUID IDs, timestamptz, foreign keys, check constraints and appropriate indexes.
- Use migrations for schema changes; do not mutate production manually.
- Do not add lookup tables for wilayas/categories or user preferences in MVP.
- No payment/refund/subscription/marketplace/ticket/itinerary/pricing/analytics/promotion/OCR tables in MVP.
- Document every schema change in `docs/DECISION_REGISTER.md` and add tests.
