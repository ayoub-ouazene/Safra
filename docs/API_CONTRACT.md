# Safra MVP API Contract (Proposed REST Surface)

Base path: `/api/v1`. All protected routes require bearer access token. JSON is used except multipart/form-data for file uploads. Exact schemas and pagination conventions must be generated/verified in FastAPI OpenAPI.

## Conventions

- UUIDs in canonical string form.
- Timestamps in ISO-8601 UTC; mobile displays `Africa/Algiers` local time.
- Currency field/price field uses DZD; trip price is informational only in MVP.
- Paginate list endpoints (`limit`, `cursor` or documented `page`/`page_size` consistently).
- Use a common error envelope: `{ "error": { "code": "...", "message": "...", "details": {}, "request_id": "..." } }`.
- Never return password hashes, refresh-token hashes, object-storage credentials, or FCM tokens to other users.
- Send an idempotency key with the first reservation submission and reuse it for retries. The endpoint also accepts requests that omit the key.

## Authentication

| Method | Endpoint | Purpose |
|---|---|---|
| POST | `/auth/register/traveler` | Start a pending Traveler email registration and return `202` |
| POST | `/auth/register/agency` | Start a pending Agency email registration and return `202` |
| GET | `/auth/registrations/{registration_id}` | Recover current registration and challenge status |
| POST | `/auth/registrations/{registration_id}/resend` | Request a replacement email code |
| POST | `/auth/registrations/{registration_id}/verify` | Verify the code, create the account and profile, and return the login token pair with `201` |
| DELETE | `/auth/registrations/{registration_id}` | Cancel a pending registration with `204` |
| POST | `/auth/login` | Authenticate with email and password |
| POST | `/auth/password-reset/request` | Request an email with `email` and optional `locale`. Returns the same `202` confirmation for eligible and ineligible addresses. |
| POST | `/auth/password-reset/confirm` | Submit `token` and `new_password`. Returns `204` and revokes the account’s previous sessions. |
| POST | `/auth/refresh` | Rotate refresh token/session |
| POST | `/auth/logout` | Revoke current session |
The registration continuation routes require the returned continuation token as `Authorization: Bearer …`. Its permissions are limited to the specified registration. Phase 3A covers email ownership for new email/password accounts. An Agency profile starts professionally unverified even after its account email is verified. [Registration request and response examples](SAFRA-2-phase-3A-registration-report.md#api-contract)

Traveler signup requires `first_name`, `last_name`, `email`, `phone_e164`, `date_of_birth`, `home_wilaya_code` and `password`. Both name parts form the stored display name (160 characters combined). Phone numbers normalize to Algerian E.164. The birth date is a calendar date in `YYYY-MM-DD` format through today in Algeria. The wilaya is a two-character catalog code. The existing backend accepts passwords of 6 to 128 characters. The mobile client checks confirmation locally. Existing email or Traveler phone conflicts return `409`.

Password recovery is unauthenticated. Email links use the configured website origin and the `/reset-password#token=…` format. Safra passes the token in the confirmation JSON body. Expired, invalid, superseded and consumed tokens return `400 PASSWORD_RESET_TOKEN_INVALID`. [Recovery request and response examples](SAFRA-23-phase-1-password-recovery-report.md#api-contract)

## Traveler profile

| Method | Endpoint | Purpose |
|---|---|---|
| GET | `/me` | Current account identity and account type |
| GET | `/me/traveler-profile` | Get traveler profile |
| PATCH | `/me/traveler-profile` | Partially update full name, account phone, birth date, home wilaya or optional city |
| GET | `/agency/me` | Get the authenticated agency profile |
| PATCH | `/agency/me` | Update editable agency profile/contact fields; verification status is server-controlled |
| GET | `/reference/wilayas` | Optional catalog endpoint; default validation uses the bundled versioned 58-entry JSON catalog with two-character codes |

The traveler profile returns `full_name`, `phone_e164`, `date_of_birth`, `home_wilaya_code` and `home_city`. Older accounts can have missing contact or profile fields. PATCH accepts individual fields and clears phone verification when the phone number changes. Account email is available through `/me` and is read-only here.

Language/theme/search settings remain local and do not need API endpoints.

## Trip discovery

| Method | Endpoint | Purpose |
|---|---|---|
| GET | `/trips` | Public published trips; filters for departure, destination, category, date, duration, price, availability |
| GET | `/trips/{trip_id}` | Trip detail, agency profile summary and media |
| GET | `/trips/{trip_id}/registration-form` | Current published registration form and field definitions |

Only `published` trips are returned publicly. Do not return private reservation data in trip responses.

## Reservations

| Method | Endpoint | Purpose |
|---|---|---|
| POST | `/trips/{trip_id}/reservations` | Submit a reservation with participant list, form version, answers, upload references and an optional idempotency key |
| GET | `/me/reservations` | Traveler's own reservations, filter by status/date |
| GET | `/reservations/{reservation_id}` | Reservation detail; traveler owner only or owning agency |
| GET | `/reservations/{reservation_id}/passes` | Traveler-owned trip tickets and current validity state |
| POST | `/reservations/{reservation_id}/withdraw` | Traveler withdraws/cancels according to policy |
| GET | `/trips/{trip_id}/announcements` | Confirmed participants only |

The reservation detail trip summary includes `cover_image_url` when a public, active cover exists. It remains available to the reservation owner after the trip is no longer published.

The `POST` reservation endpoint is online-only. It must verify form version, companion rules and files, create rows in one transaction and create an agency notification. Pending requests do not hold seats; agency decisions recheck capacity transactionally. Agencies may confirm, reject or waitlist selected pending requests individually or in bulk.

A traveler can hold one active reservation per trip. Active statuses are `pending_review`, `confirmed`, `waitlisted` and `cancellation_requested`. After `rejected`, `cancelled_by_traveler` or `cancelled_by_agency`, a traveler may rebook if the usual requirements are met. Clients that send a key use a fresh one for the new booking.

Each confirmed participant has one signed trip ticket. The `/passes` endpoint returns a code only while the reservation is `confirmed`, the trip is `published`, and its end time has not passed. A cancellation request suspends every ticket immediately. The QR contains no personal details; future check-in must validate it against the current server state. Saved or shared images cannot be remotely erased, but invalid codes will be rejected.

Once the request passes authentication and schema validation, reservation submission resolves conflicts in this order.

1. A matching key for this traveler and trip returns HTTP 201 with the original reservation in its current status, even after it becomes terminal or the trip is cancelled. A key previously used by this traveler on another trip returns HTTP 409 `IDEMPOTENCY_KEY_CONFLICT`.
2. For a new booking, the trip must exist and be published. A cancelled trip returns `TRIP_CANCELLED`.
3. An existing active reservation returns HTTP 409 `ACTIVE_RESERVATION_EXISTS` with `error.details.reservation_id` and `error.details.status` for the authenticated booker's reservation.
4. The usual form, companion, capacity, answer and file checks apply. Successful creation returns HTTP 201.

Concurrent same-key requests replay the winner. If a conflicting row changes again before it can be read after a database conflict, the endpoint may return HTTP 409 `RESERVATION_STATE_CONFLICT` so the client can retry. Requests without a key still enforce active uniqueness.

## Agency trip and form management

| Method | Endpoint | Purpose |
|---|---|---|
| GET | `/agency/me` | Current agency profile |
| PATCH | `/agency/me` | Update agency profile/contact fields |
| GET | `/agency/trips` | Agency's trips, including draft/published/completed/cancelled/archived |
| POST | `/agency/trips` | Create draft trip |
| PATCH | `/agency/trips/{trip_id}` | Update own draft trip |
| GET | `/agency/trips/{trip_id}/published-details` | Read the editable published trip, its revision and check-in lock |
| PATCH | `/agency/trips/{trip_id}/published-details` | Update permitted fields on an upcoming published trip and notify affected travelers |
| POST | `/agency/trips/{trip_id}/publish` | Validate required details/media/form and publish |
| POST | `/agency/trips/{trip_id}/cancel` | Cancel own trip and notify affected travelers |
| GET | `/agency/trips/{trip_id}/cover` | Current cover as `{file_id, url}`, or JSON null. Requires the owning agency. |
| GET | `/agency/trips/{trip_id}/registration-form` | Current/draft form version |
| PUT | `/agency/trips/{trip_id}/registration-form/draft` | Save draft form; published version remains immutable |
| POST | `/agency/trips/{trip_id}/registration-form/publish` | Publish new immutable version |
| GET | `/agency/trips/{trip_id}/reservations` | List requests for owned trip, status filters |
| GET | `/agency/reservations/{reservation_id}` | Full request and answers for owned trip |
| GET | `/agency/trips/{trip_id}/participants` | Confirmed participant roster for owned trip |
| POST | `/agency/reservations/{reservation_id}/decision` | Decide a pending request, manually confirm a waitlisted request, or approve a requested cancellation |
| GET | `/agency/trips/{trip_id}/participants` | Confirmed participant roster |
| GET | `/agency/trips/{trip_id}/waiting-list` | FIFO waitlist |
| POST | `/agency/trips/{trip_id}/announcements` | Create and publish a one-way announcement |

A confirmed traveler's withdrawal sets `cancellation_requested`. Its whole group stays on the roster and consumes capacity. Agencies can filter the trip's reservations with `reservation_status=cancellation_requested`. The owning agency sends `{"decision":"approve_cancellation"}` to the existing decision endpoint. Approval records history, releases the group's seats and creates in-app notifications in one transaction. A repeat or invalid decision returns 409. There is no cancellation rejection transition or automatic waitlist confirmation.

### Published trip details

Both published-details endpoints require an authenticated agency owner with ownership of an upcoming `published` trip. The response is `{"trip": {…}, "revision": "…", "operations_locked": false}`. Treat `revision` as opaque and send it as `expected_revision` with the changed fields. The PATCH accepts `title`, `description`, `starts_at`, `ends_at`, `departure_wilaya_code`, `departure_city`, `departure_location`, `destination_wilaya_code`, `destination_city`, and `destination_location`. Timestamps require an offset and are normalized to UTC. The server recalculates inclusive Algeria calendar days for schedule edits. Unknown keys, explicit nulls, invalid wilayas and invalid dates return 422.

Reopen the editor after a `409 TRIP_REVISION_CONFLICT`. An identical retry or an empty changeset returns the current details without another notification. `409 TRIP_STATE_CONFLICT` means the trip is no longer eligible. `operations_locked` indicates check-in has opened at least once. Location and schedule changes then return `409 TRIP_CHECKIN_STARTED`, including after check-in closes. Title and description remain editable until departure. Missing and non-owned trips return 404. Pricing, seats, forms, reservations, and pass identities are outside this endpoint's payload.

## Files

| Method | Endpoint | Purpose |
|---|---|---|
| POST | `/files/upload-image` | Upload multipart `image`, `purpose=trip_image`, `trip_id` and `is_cover`. To replace the cover, set `is_cover=true` and supply its current `replace_cover_id`. A stale or missing expected cover on replacement returns 409. |
| POST | `/files/presign-upload` | Obtain a short-lived FastAPI-signed Cloudinary upload authorization; secret never reaches Flutter |
| POST | `/files/complete-upload` | Confirm upload metadata and create `file_assets` row |
| GET | `/files/{file_id}/access` | Return authorized public URL or short-lived signed URL |

Cloudinary is the MVP object-storage provider. Use signed FastAPI uploads, persist the Cloudinary public ID in existing `file_assets.object_key`, and never store large binary files directly in PostgreSQL. Trip images are public; reservation attachments use authorized signed delivery.

## Notifications and devices

| Method | Endpoint | Purpose |
|---|---|---|
| GET | `/me/notifications` | Current user's notification inbox |
| PATCH | `/me/notifications/{notification_id}/read` | Mark one notification as read |
| POST | `/me/notifications/read-all` | Mark all read |
| PUT | `/me/push-devices` | Register/update FCM token and platform |
| DELETE | `/me/push-devices/{device_id}` | Revoke device token on logout/disable |

`trip_updated` notifications include `data_json.trip_title` and `data_json.changed_fields`. `related_trip_id` identifies the updated trip. `related_reservation_id` is present when the recipient owns an active reservation. Verified linked companions without ownership receive a trip-only target. Notifications and push outbox rows commit with the trip. Push uses the existing delivery and retry path after commit.

## Suggested response shapes

### Trip summary

For domestic expeditions, `duration_days` counts calendar dates in Algeria
(UTC+01:00), including both the start and end date. The range is 1 to 365 days.
Create requests include the matching duration. A draft PATCH may send either
date alone. The server recalculates using the other stored date and returns
HTTP 422 for a conflicting duration or an end instant before the start.

```json
{
  "id": "uuid",
  "title": "Timimoun Red Oasis Trek",
  "category_code": "sahara",
  "departure": {"wilaya_code": "16", "city": "Algiers", "location": "Ruisseau Station, Gate 2"},
  "destination": {"wilaya_code": "01", "city": "Adrar", "location": "Timimoun"},
  "starts_at": "2026-11-14T05:00:00Z",
  "ends_at": "2026-11-16T17:00:00Z",
  "duration_days": 3,
  "price_per_person_dzd": "18500.00",
  "capacity": 24,
  "confirmed_seats": 18,
  "available_seats": 6,
  "cover_image": {"url": "https://...", "alt_text": "..."},
  "agency": {"id": "uuid", "name": "Nomad Algeria", "verification_status": "unverified"}
}
```

### Reservation create request (illustrative)

```json
{
  "form_version_id": "uuid",
  "participants": [
    {"is_primary": true, "full_name": "Amina Benali", "phone_e164": "+213..."},
    {"is_primary": false, "full_name": "Yasmine Benali"}
  ],
  "booking_answers": [{"field_id": "uuid", "value": "..."}],
  "participant_answers": [
    {"participant_index": 0, "field_id": "uuid", "value": "..."}
  ],
  "file_answer_ids": []
}
```

The exact response contract and upload staging flow must be finalized during implementation. Do not copy this illustrative structure blindly if a better validated shape is adopted; update the document and generated client types together.

## Reservation response

Return `reference_code`, `status`, participant count, trip summary, `submitted_at`, next action, and current status history. Never expose companion details to other travelers.
