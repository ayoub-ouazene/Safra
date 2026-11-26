# Safra MVP Security and Testing Baseline

## 1. Authentication

- Hash passwords with Argon2id or another reviewed modern password-hashing scheme.
- Rate-limit login, registration, password reset and verification-code endpoints.
- Avoid revealing whether an email/phone exists in password-reset responses.
- Use short-lived access tokens and rotating refresh tokens.
- Store hashed refresh tokens server-side; revoke on logout, password reset and suspected compromise.
- Store refresh token only in Android Keystore/iOS Keychain-backed secure storage.
- Do not log passwords, tokens, FCM tokens, or submitted documents.

## 2. Authorization

- `users.account_type` and `account_status` are loaded from server data.
- Every agency endpoint verifies agency ownership of the trip/resource.
- Every traveler endpoint verifies reservation ownership.
- Companion data is visible only to the booker and owning agency within authorized workflows.
- Trip announcements are readable only to confirmed participants for that trip.
- Never rely on hidden buttons or route guards as authorization.

## 3. Registration forms and uploaded files

- Validate field IDs against the exact published form version.
- Validate field type, choice options, required values, and participant/booking scope on the server.
- Validate file extension, MIME type (not extension alone), size, maximum count, upload user, purpose and associated form field.
- Generate object keys server-side; never accept arbitrary client storage paths.
- Use Cloudinary private delivery for reservation attachments and short-lived authorized signed download links; the Cloudinary secret remains backend-only.
- Do not cache private attachments locally by default.
- Define retention and deletion policy for personal data/documents before production.
- Consider malware scanning for user-uploaded files; OCR/identity verification remains out of MVP.

## 4. Reservation correctness

- Reservation submission uses an idempotency key to avoid duplicates from retries.
- Capacity decision is made in the backend transaction with a trip row lock.
- Only confirmed seats count under the proposed rule.
- Status update, status-history row and notification record commit atomically.
- Validate allowed state transitions in the service layer.
- Never allow client to submit `status=confirmed` or another privileged status.

## 5. Notifications

- Push payloads contain minimal information and no sensitive participant documents.
- In-app notification is stored independently of push delivery.
- Validate and retire invalid FCM tokens in the asynchronous worker; push failures never roll back committed in-app notifications.
- Do not send promotional notifications in MVP.

## 6. Privacy and retention

- Collect only data required for a specific trip registration.
- Keep account profile details separate from one-off form answers.
- Restrict agency access to its own trips and reservations.
- Provide a documented account deletion/deactivation policy.
- Clear account-scoped device cache on logout.
- Avoid transmitting form answers or documents to analytics/logging tools.
- Review Algerian personal-data obligations before launch; this document is engineering guidance, not legal advice.

## 7. Required tests

### Unit tests
- Input validation and password policy.
- Wilaya/category code validation.
- Form field type/options/required rules.
- Reservation state transition map.
- Companion count calculations.
- Seat count calculation.
- Notification event mapping.

### Integration tests (PostgreSQL)
- Register traveler/agency and profile-type rules.
- Agency ownership restrictions.
- Publish trip validation.
- Form version immutability and reservation snapshot.
- Upload metadata and private access authorization.
- Reservation create idempotency.
- Concurrent confirmation does not oversell capacity.
- Traveler cancellation creates agency notification.
- Agency decision creates traveler notification.
- Confirmed-participant-only announcement access.
- FCM failure does not roll back in-app notification.

### Flutter tests
- Theme tokens and reusable components.
- Form field rendering and validation.
- Companion management.
- Reservation states.
- Cached/offline/stale screen states.
- Logout clears private cache.

### Release checks
- `flutter analyze` and Flutter tests pass.
- Backend lint/type checks and pytest pass.
- Alembic migration applies on clean PostgreSQL and upgrades from previous revision.
- OpenAPI schema reviewed.
- No secrets in git history/build artifacts.
- Android and iOS build smoke tests pass.
