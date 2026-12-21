# MVP Schema Review Checklist

## Table count

Expected MVP tables: **18**. No post-MVP modules are represented in `schema_mvp.sql`.

## Must-pass database tests

### Account and profile
- [ ] A user must have email or phone.
- [ ] Email uniqueness is case-insensitive.
- [ ] Phone uniqueness is enforced when present.
- [ ] Account type is only `traveler` or `agency_owner` in MVP.
- [ ] Traveler/agency profile type matches account type (service-level test).
- [ ] Agency owner has at most one agency profile.
- [ ] New agency verification status defaults to `unverified`.

### Trip and media
- [ ] End date/time is on or after the start date/time.
- [ ] Capacity and duration are positive.
- [ ] Price is nonnegative DZD.
- [ ] Wilaya codes are strings, not integer values.
- [ ] One cover image maximum per trip.
- [ ] Published trip must have `published_at`; service must also require required trip fields and a cover image.
- [ ] Only agency owner may mutate its own trip (API integration test).

### Form versions
- [ ] One current form version per trip at a time.
- [ ] Current form version must be published.
- [ ] Published form version is immutable by service policy.
- [ ] Reservation references the exact form version used at submission.
- [ ] A reservation answer's form field belongs to the same form version.
- [ ] Booking-scoped answer has no participant; participant-scoped answer has a participant from that reservation.

### Reservations
- [ ] Idempotency key prevents duplicate submission retries.
- [ ] `uq_reservations_active_trip_booker` limits each traveler to one active reservation per trip.
- [ ] The [read-only duplicate audit](audit_active_reservation_duplicates.sql) returns zero groups before the active reservation index is added.
- [ ] Reservation includes at least one participant.
- [ ] Exactly one primary participant exists.
- [ ] `seat_count` equals participant-row count.
- [ ] Companion permissions and limit are validated.
- [ ] Allowed status transition map is tested.
- [ ] Every transition writes history in the same transaction.
- [ ] Capacity race test: simultaneous confirmations cannot exceed capacity.
- [ ] Pending reservations do not count against capacity under the proposed MVP rule.
- [ ] Waitlist order is deterministic FIFO.
- [ ] Traveler can see only own reservations.
- [ ] Agency can see only reservations for trips it owns.

### Announcements and notifications
- [ ] Only agency owner of trip can publish announcements.
- [ ] Only confirmed participants can read the announcements for a trip.
- [ ] Agency receives notification for new request and traveler cancellation.
- [ ] Traveler receives notification when agency changes reservation status or publishes announcement.
- [ ] Notification row persists if FCM delivery fails.
- [ ] Invalid/expired FCM tokens can be disabled.

### File security
- [ ] Trip images and private reservation uploads use distinct purposes/visibility.
- [ ] File type, byte size, ownership, count and field type are validated.
- [ ] Private object keys are not public URLs.
- [ ] Download authorization checks reservation ownership/agency ownership.
- [ ] File upload malware scanning policy/provider is documented before production, even though document OCR is excluded.

## Important design note

The SQL blueprint enforces relational structure, but not every cross-table domain invariant. FastAPI service transactions and integration tests are required. Do not describe the schema as production-validated until it has been migrated and tested against PostgreSQL.
