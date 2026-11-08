# Safra MVP Implementation Readiness Checklist

## Product decisions

- [x] Historical 58-wilaya catalogue selected; matching versioned Flutter/FastAPI catalogs contain exactly 58 two-character-coded entries.
- [ ] Trip category codes frozen.
- [ ] Reservation cancellation behavior confirmed for pending and confirmed reservations.
- [ ] Companion booking default and maximum confirmed.
- [ ] Waitlist policy confirmed; six-hour offer timer explicitly in or out.
- [ ] Signup verification and password-reset delivery channel selected.
- [x] Cloudinary provider selected; FastAPI-signed uploads, backend-only secret, public trip images and private reservation attachments documented.
- [ ] File type/size/count policy approved.
- [ ] Data retention and user/account deletion policy reviewed.

## Backend setup

- [ ] FastAPI project bootstrapped.
- [ ] Local PostgreSQL and Neon development branch ready.
- [ ] SQLAlchemy/Alembic configured.
- [ ] Initial 18-table migration reviewed and tested.
- [ ] Authentication, authorization and rate limiting implemented.
- [ ] OpenAPI contract checked against `docs/API_CONTRACT.md`.
- [ ] Reservation capacity transaction/concurrency integration tests pass.
- [ ] Cloudinary storage adapter implemented.
- [ ] Notification queue/worker and FCM integration tested.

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
