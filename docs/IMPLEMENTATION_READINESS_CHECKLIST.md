# Safra MVP Implementation Readiness Checklist

## Product decisions

- [x] Historical 58-wilaya catalogue selected; matching versioned Flutter/FastAPI catalogs contain exactly 58 two-character-coded entries.
- [x] Initial trip-category codes agreed: sahara, hiking, camping, cultural, beach, family, school and others; localized labels remain to add.
- [x] Reservation cancellation behavior confirmed: pending/waitlisted cancel immediately; confirmed requires agency approval with no rejection transition.
- [x] Companion booking and trip participant limits are configured by each agency.
- [x] Waitlist policy confirmed: pending requests may be rejected or waitlisted individually or in bulk; released seats trigger individual notifications and manual agency confirmation; no automatic assignment/timer.
- [x] MVP email ownership verification is excluded; structurally valid email addresses are accepted. Email verification and password recovery are post-MVP.
- [x] No agency verification workflow or admin app in MVP; agencies remain unverified and may publish. The schema status field is reserved for a future independent admin dashboard.
- [x] Cloudinary provider selected; FastAPI-signed uploads, backend-only secret, public trip images and private reservation attachments documented.
- [x] File policy approved: PDF/JPG/JPEG/PNG/WEBP, 10 MB per file, 5 files per field and 30 MB per reservation.
- [x] Simple MVP account-deactivation/deletion policy agreed; retention periods remain to be set before production.

## Backend setup

- [x] FastAPI foundation bootstrapped and verified.
- [x] Neon development database migrated with the 18-table MVP schema.
- [x] SQLAlchemy/Alembic configured.
- [x] Initial 18-table migration applied to Neon and schema integrity checked.
- [x] MVP registration/login/refresh/logout and bearer authentication implemented; rate limiting remains to add.
- [x] Traveler and agency profile reads/updates enforce account-type ownership.
- [x] Agency reservation management, traveler cancellation, confirmed participant roster, announcements and notification inbox APIs implemented and tested.
- [x] OpenAPI contract checked against `docs/API_CONTRACT.md`; implemented endpoint inventory reconciled with the contract.
- [x] Reservation capacity transaction/concurrency behavior verified against direct Neon PostgreSQL through the end-to-end MVP workflow.
- [x] Cloudinary signed-upload metadata adapter implemented and covered by unit tests; real Cloudinary delivery remains environment-dependent.
- [ ] Notification queue/worker and FCM integration tested (FCM credentials intentionally removed; reconfigure when implementing push).

## Flutter foundation

- [ ] Approved Figma frames mapped to screen routes.
- [ ] Exact theme tokens implemented.
- [ ] Inter font integrated from a licensed source.
- [ ] Router/auth guard in place.
- [ ] State management and repository boundaries in place.
- [ ] Local Drift schema/migrations tested.
- [ ] Secure token storage tested.
- [ ] Wilaya/category catalog version aligned with backend.
- [ ] Empty/loading/error/offline states implemented.
- [ ] Arabic RTL and French length testing included in readiness review.

## Release readiness

- [ ] No payment or post-MVP feature accidentally enabled.
- [ ] Private files not publicly accessible.
- [ ] No secrets in source repository or mobile bundle.
- [ ] Logout/account switch clears private local data.
- [ ] App/API authorization tests pass.
- [ ] App store privacy disclosures and terms are reviewed.
- [ ] Monitoring, backups and incident process documented.
