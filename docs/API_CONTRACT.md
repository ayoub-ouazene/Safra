# Safra MVP API Contract (Proposed REST Surface)

Base path: `/api/v1`. All protected routes require bearer access token. JSON is used except multipart/form-data for file uploads. Exact schemas and pagination conventions must be generated/verified in FastAPI OpenAPI.

## Conventions

- UUIDs in canonical string form.
- Timestamps in ISO-8601 UTC; mobile displays `Africa/Algiers` local time.
- Currency field/price field uses DZD; trip price is informational only in MVP.
- Paginate list endpoints (`limit`, `cursor` or documented `page`/`page_size` consistently).
- Use a common error envelope: `{ "error": { "code": "...", "message": "...", "details": {}, "request_id": "..." } }`.
- Never return password hashes, refresh-token hashes, object-storage credentials, or FCM tokens to other users.
- Use idempotency key for reservation submission.

## Authentication

| Method | Endpoint | Purpose |
|---|---|---|
| POST | `/auth/register/traveler` | Create traveler account/profile; validates email structure but does not verify ownership in MVP |
| POST | `/auth/register/agency` | Create agency-owner account/profile; agency starts unverified; validates email structure but does not verify ownership in MVP |
| POST | `/auth/login` | Authenticate with email and password |
| POST | `/auth/refresh` | Rotate refresh token/session |
| POST | `/auth/logout` | Revoke current session |
Password reset and email ownership verification are post-MVP; no password-reset or verification endpoints are exposed in the MVP. Email addresses must be structurally valid but are not verified in the MVP. Do not invent OAuth endpoints.

## Traveler profile

| Method | Endpoint | Purpose |
|---|---|---|
| GET | `/me` | Current account identity and account type |
| GET | `/me/traveler-profile` | Get traveler profile |
| PATCH | `/me/traveler-profile` | Update full name and optional home location |
| GET | `/agency/me` | Get the authenticated agency profile |
| PATCH | `/agency/me` | Update editable agency profile/contact fields; verification status is server-controlled |
| GET | `/reference/wilayas` | Optional catalog endpoint; default validation uses the bundled versioned 58-entry JSON catalog with two-character codes |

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
| POST | `/trips/{trip_id}/reservations` | Submit reservation with participant list, form version, answers and upload references; requires idempotency key |
| GET | `/me/reservations` | Traveler's own reservations, filter by status/date |
| GET | `/reservations/{reservation_id}` | Reservation detail; traveler owner only or owning agency |
| POST | `/reservations/{reservation_id}/withdraw` | Traveler withdraws/cancels according to policy |
| GET | `/trips/{trip_id}/announcements` | Confirmed participants only |

The `POST` reservation endpoint is online-only. It must verify form version, companion rules and files, create rows in one transaction and create an agency notification. Pending requests do not hold seats; agency decisions recheck capacity transactionally. Agencies may confirm, reject or waitlist selected pending requests individually or in bulk.

## Agency trip and form management

| Method | Endpoint | Purpose |
|---|---|---|
| GET | `/agency/me` | Current agency profile |
| PATCH | `/agency/me` | Update agency profile/contact fields |
| GET | `/agency/trips` | Agency's trips, including draft/published/completed/cancelled/archived |
| POST | `/agency/trips` | Create draft trip |
| PATCH | `/agency/trips/{trip_id}` | Update own trip |
| POST | `/agency/trips/{trip_id}/publish` | Validate required details/media/form and publish |
| POST | `/agency/trips/{trip_id}/cancel` | Cancel own trip and notify affected travelers |
| GET | `/agency/trips/{trip_id}/registration-form` | Current/draft form version |
| PUT | `/agency/trips/{trip_id}/registration-form/draft` | Save draft form; published version remains immutable |
| POST | `/agency/trips/{trip_id}/registration-form/publish` | Publish new immutable version |
| GET | `/agency/trips/{trip_id}/reservations` | List requests for owned trip, status filters |
| GET | `/agency/reservations/{reservation_id}` | Full request and answers for owned trip |
| GET | `/agency/trips/{trip_id}/participants` | Confirmed participant roster for owned trip |
| POST | `/agency/reservations/{reservation_id}/decision` | Confirm/reject/waitlist one request; bulk operation may apply decisions to selected requests |
| GET | `/agency/trips/{trip_id}/participants` | Confirmed participant roster |
| GET | `/agency/trips/{trip_id}/waiting-list` | FIFO waitlist |
| POST | `/agency/trips/{trip_id}/announcements` | Create and publish a one-way announcement |

## Files

| Method | Endpoint | Purpose |
|---|---|---|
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
