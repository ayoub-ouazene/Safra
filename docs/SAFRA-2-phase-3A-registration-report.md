# SAFRA-2 Phase 3A registration report

Traveler and Agency email/password signup now verifies mailbox ownership before Safra creates the permanent account. The existing registration URLs start the verification flow and return `202`. Verification returns the normal access and refresh tokens only after the database commits the account, profile, initial session, and OTP consumption. The work is local on `feature/s2-email-verification`, based on `aec6406`.

## Architecture and persistence

1. The existing Traveler and Agency validators normalize the submitted fields. The service checks the canonical email and, for Travelers, the normalized Algerian phone against existing accounts.
2. Safra generates a pending registration UUID and a 32-byte random continuation credential. It stores the credential's SHA-256 digest, an Argon2 hash of the password, and the validated profile fields. Several pending registrations can share an address without reserving it. The account uniqueness constraints apply when registration completes.
3. Phase 2 creates an OTP for the canonical email and server-owned registration UUID. It enforces cooldown, code expiry, failed-attempt budgets, and issuance quotas. Phase 1 renders and submits the email in the requested locale. The pending registration commits before delivery, and no database transaction spans the Brevo request.
4. Safra records completion through the OTP service's `on_verified` callback. The callback locks and rechecks the pending registration, resolves account conflicts, and creates the user, role profile, and Safra session in the OTP transaction. A failure rolls back all of those writes together. A retry of a completed registration returns its status or directs the caller to sign in.

Revision `20261218_0008` is a child of `20261217_0007`. It adds `pending_registrations`, its expiry index, and constraints for the role, timestamps, and active or terminal state. The ORM now maps the existing `users.email_verified_at` column from `20261124_0001`. New email/password accounts receive a verification timestamp from the server-side OTP proof. Agency professional verification remains a separate profile status and starts at `unverified`.

The pending registration has a 20-minute lifetime. The first challenge uses the configured OTP lifetime, capped by the pending deadline. Replacements keep the original challenge expiry and failed-attempt count. Completion and cancellation clear the pending password hash and role data. Expired rows can be removed by the expiry index after a proposed 24-hour recovery grace period, alongside Phase 2's OTP and rate-bucket retention. Scheduling cleanup remains operational work.

## API contract

All paths are relative to `/api/v1`. On start, `?locale=en`, `fr`, or `ar` selects the email language. Phase 1 accepts regional equivalents and provides its existing fallback. The locale stays with the pending registration.

| Method and path | Request | Success |
| --- | --- | --- |
| `POST /auth/register/traveler` | Existing Traveler fields and password | `202` with the pending state and a continuation credential |
| `POST /auth/register/agency` | Existing Agency fields and password | `202` with the same pending response shape |
| `GET /auth/registrations/{id}` | Continuation bearer credential | `200` with current state and challenge details |
| `POST /auth/registrations/{id}/resend` | Continuation bearer credential and `{"challenge_id":"<current UUID>"}` | `202` with the replacement challenge. An empty object recovers the first dispatch when a challenge is absent, or reads the existing challenge without sending. |
| `POST /auth/registrations/{id}/verify` | Continuation bearer credential and `{"challenge_id":"<current UUID>","code":"012345"}` | `201` with the existing login response |
| `DELETE /auth/registrations/{id}` | Continuation bearer credential | `204`, including repeat cancellation |

Traveler start example

```json
{
  "email": "traveler@example.com",
  "password": "<local-test-password>",
  "first_name": "Test",
  "last_name": "Traveler",
  "phone_e164": "0555000001",
  "date_of_birth": "1998-03-12",
  "home_wilaya_code": "16"
}
```

Agency start example

```json
{
  "email": "agency@example.com",
  "password": "<local-test-password>",
  "agency_name": "Test Agency",
  "contact_phone_e164": "0555000002",
  "city": "Oran",
  "wilaya_code": "31"
}
```

Example start response. Protected status and resend use the same shape without `continuation_token`.

```json
{
  "registration_id": "df13595a-7528-45ac-9f4a-ae847f85d77b",
  "account_type": "traveler",
  "state": "pending",
  "expires_at": "2026-12-18T12:50:00Z",
  "challenge": {
    "challenge_id": "a14bbac2-3a87-45ff-85d8-4c2ee61931ad",
    "expires_at": "2026-12-18T12:40:00Z",
    "resend_after": "2026-12-18T12:31:00Z",
    "delivery_status": "accepted"
  },
  "resend_available": false,
  "continuation_token": "<opaque-registration-credential>"
}
```

Use `Authorization: Bearer <opaque-registration-credential>` for continuation calls. `state` is `pending`, `completed`, `cancelled`, or `expired`. A challenge can be absent. `resend_available` reflects the current cooldown, expiry, and attempt budget. Submission still checks the current request and OTP quotas. Delivery can be `pending`, `accepted`, `failed`, or `uncertain`. Accepted means Brevo acknowledged the request. An uncertain recipient can verify any code they received. A failed or pending dispatch can be replaced after cooldown.

Example successful verification response

```json
{
  "access_token": "<Safra JWT>",
  "refresh_token": "<Safra refresh credential>",
  "token_type": "bearer",
  "expires_in": 900,
  "account_type": "traveler"
}
```

Errors use Safra's existing `error.code`, `message`, `details`, and `request_id` envelope.

| Status | Codes and handling |
| --- | --- |
| `400` | `REGISTRATION_CODE_INVALID` for incorrect or mismatched codes and superseded challenges |
| `404` | `REGISTRATION_NOT_FOUND` for unknown registrations or absent, invalid, or mismatched credentials |
| `409` | `ACCOUNT_ALREADY_EXISTS` for a committed email or Traveler phone conflict. `REGISTRATION_COMPLETED` directs the caller to sign in. `REGISTRATION_CHALLENGE_CHANGED` directs the caller to refresh protected status before resending. |
| `410` | `REGISTRATION_ENDED` for an expired or cancelled registration |
| `422` | Existing request validation plus `REGISTRATION_EMAIL_INVALID` for an address the email service cannot accept |
| `429` | Request or OTP rate limit, resend cooldown, or exhausted guesses. Time-based limits return `details.retry_after_seconds`. |
| `503` | `REGISTRATION_UNAVAILABLE` for configuration or persistence failures |

## Security, recovery, and compatibility

- The continuation token appears only at start, travels in the authorization header, and is compared against its stored digest in constant time. It authorizes one registration and has no access to Safra account routes. The UUID alone grants no authority. Completion responses and the start and status responses carry `Cache-Control: no-store`. Passwords, OTPs, provider responses, and stored hashes stay out of response bodies and routine logs.
- All registration routes charge persistent one-minute budgets before looking up accounts, credentials, or UUIDs. Start is limited to 6 requests per IP and 120 globally per minute. Continuation is limited to 30 per IP and 600 globally per minute. The service reads the ASGI peer, ignores forwarding headers supplied as request data, and falls back to the global budget when the peer is absent or unusable. Phase 2's address, context, IP, and attempt limits remain in force. A reverse proxy must establish the ASGI peer through an explicitly trusted forwarding configuration. [FastAPI proxy configuration](https://fastapi.tiangolo.com/advanced/behind-a-proxy/)
- Protected status recovers a lost resend response and returns the current challenge. A lost verification response is recovered by normal sign-in if status is completed. A caller who never received the initial continuation token starts again, within the existing quotas. That fresh start cannot inspect or take control of the earlier attempt. An email already in flight when a registration is cancelled can still reach the inbox. The cancelled registration cannot complete.
- An email change requires starting a new registration and verifying its own code. A competing signup can claim the permanent email or Traveler phone only through the existing database uniqueness constraints. Known constraint violations return a generic contact conflict. That `409` still signals a conflict to a rate-limited caller. Evaluate the product's enumeration policy before a public rollout. [OWASP email validation and verification guidance](https://cheatsheetseries.owasp.org/cheatsheets/Email_Validation_and_Verification_Cheat_Sheet.html)
- Existing password accounts can still log in, refresh, log out, and access their original roles. Phase 3A does not backfill email verification. For historical accounts, consider a separate authenticated mailbox-ownership flow and a support recovery policy for addresses claimed before verification was mandatory. Phase 3B should coordinate the mobile rollout because older clients expect a session at signup and now receive a pending response.
- The future Google path can create an ordinary Safra account and session directly after server-side identity proof and set the same email verification timestamp. It can support a nullable password after the OAuth migration. Email/password signup remains gated by OTP. Existing account linking still needs proof of ownership of the existing Safra account. The database prevents duplicate canonical emails if both registration methods race.

SAFRA-2's head is `20261218_0008`. The independent PR #27 review identified OAuth revision `20261215_0007`. These branches meet at `20261207_0006` through SAFRA-2's earlier `20261217_0007`. When the OAuth code is ready, run `alembic heads` on the combined tree and merge its actual two heads. With the currently known revisions, run `alembic merge -m "Merge Google auth and email registration heads" 20261215_0007 20261218_0008`. Retain the existing revisions, verify a single head, and upgrade isolated databases starting from the common ancestor and each branch head. [Alembic branches and merges](https://alembic.sqlalchemy.org/en/latest/branches.html)

## Verification

| Check | Result |
| --- | --- |
| Focused registration, authentication, OTP, and Brevo unit tests | 116 passed |
| Full backend unit suite | 195 passed with three existing Firebase deprecation warnings |
| Isolated PostgreSQL 17.12 integration tests | 14 passed, including three registration races, seven OTP concurrency tests, and trip and MVP regressions |
| PostgreSQL migration | Full upgrade, downgrade to `20261217_0007`, and re-upgrade passed. The downgrade preserved the Phase 2 tables and a historical account with a NULL verification timestamp. |
| Ruff | New and changed application code and focused test files passed. The backend-wide baseline decreased from 215 to 205 findings. |
| `git diff --check` | Passed |

Tests used Conda `cms`, Python 3.14.10, and pytest 8.4.2 loaded from an ignored workspace cache because the Conda installation has pytest 9.2.0 and the project pins pytest below 9. Brevo was mocked, and PostgreSQL ran on a disposable loopback cluster. The live Cloudinary/Neon checks and real OTP inbox delivery were outside automated verification.

## Manual end-to-end verification in PowerShell

Use a local PostgreSQL server on port 5432 with `createdb` on PATH. The backend reads Brevo and OTP configuration from the existing ignored `backend/.env`. This script explicitly uses a fresh local database for both migration and runtime. Run it in one terminal and leave the loopback API running.

```powershell
Set-Location 'C:\Ayyoub\Safra\backend'
$conda = Join-Path $env:USERPROFILE 'miniconda3\Scripts\conda.exe'
$dbName = 'safra_otp_test_manual_' + [Guid]::NewGuid().ToString('N').Substring(0, 12)
$env:PGPASSWORD = [System.Net.NetworkCredential]::new('', (Read-Host 'Local PostgreSQL password' -AsSecureString)).Password
createdb -h 127.0.0.1 -p 5432 -U postgres $dbName
if ($LASTEXITCODE -ne 0) { throw 'Could not create the local test database' }
$env:DATABASE_URL = "postgresql+psycopg://postgres@127.0.0.1:5432/$dbName"
$env:MIGRATION_DATABASE_URL = $env:DATABASE_URL
$env:SECRET_KEY = [Guid]::NewGuid().ToString('N') + [Guid]::NewGuid().ToString('N')
& $conda run -n cms --no-capture-output python -m alembic upgrade head
if ($LASTEXITCODE -ne 0) { throw 'Migration failed' }
& $conda run -n cms --no-capture-output python -m uvicorn app.main:app --host 127.0.0.1 --port 8000 --no-proxy-headers
```

Run the next block in a second terminal. Enter an inbox you control. Run it once for each role, using a different inbox address for each completed registration.

```powershell
$base = 'http://127.0.0.1:8000/api/v1/auth'
$role = Read-Host 'Enter traveler or agency'
if ($role -notin @('traveler', 'agency')) { throw 'Choose traveler or agency' }
$email = Read-Host 'Test inbox address'
$password = [System.Net.NetworkCredential]::new('', (Read-Host 'Test account password' -AsSecureString)).Password
$body = @{ email = $email; password = $password }
if ($role -eq 'traveler') {
    $body.first_name = 'Test'
    $body.last_name = 'Traveler'
    $body.phone_e164 = '0555000001'
    $body.date_of_birth = '1998-03-12'
    $body.home_wilaya_code = '16'
} else {
    $body.agency_name = 'Test Agency'
    $body.contact_phone_e164 = '0555000002'
}
$start = Invoke-RestMethod -Method Post -Uri "$base/register/${role}?locale=en" -ContentType 'application/json' -Body ($body | ConvertTo-Json)
$headers = @{ Authorization = "Bearer $($start.continuation_token)" }
$pending = "$base/registrations/$($start.registration_id)"
$status = Invoke-RestMethod -Method Get -Uri $pending -Headers $headers
$status | Select-Object state, expires_at, resend_available, challenge
$code = [System.Net.NetworkCredential]::new('', (Read-Host 'Code from your inbox' -AsSecureString)).Password
$verifyBody = @{ challenge_id = $status.challenge.challenge_id; code = $code } | ConvertTo-Json
$auth = Invoke-RestMethod -Method Post -Uri "$pending/verify" -Headers $headers -ContentType 'application/json' -Body $verifyBody
$auth | Select-Object account_type, expires_in
Invoke-RestMethod -Method Get -Uri "$base/session" -Headers @{ Authorization = "Bearer $($auth.access_token)" }
```

To check resend before verification, post `@{challenge_id = $status.challenge.challenge_id} | ConvertTo-Json` to `"$pending/resend"` with the same headers and content type. Expect `429` during cooldown. After cooldown, read `$status` again and use the new message. To check recovery after verification, repeat the protected status request and confirm `completed`, then repeat the verification call and expect `409` with `REGISTRATION_COMPLETED`. Use `/auth/login` to recover a session if the original token response was lost.

## Files

| Area | Files |
| --- | --- |
| Registration and accounts | [registration.py](../backend/app/modules/auth/registration.py), [router.py](../backend/app/modules/auth/router.py), [schemas.py](../backend/app/modules/auth/schemas.py), [service.py](../backend/app/modules/auth/service.py) |
| Persistence | [models.py](../backend/app/db/models.py), [models_registration.py](../backend/app/db/models_registration.py), [20261218_0008_pending_registrations.py](../backend/alembic/versions/20261218_0008_pending_registrations.py) |
| Phase 2 integration | [OTP service](../backend/app/modules/email_otp/service.py), [OTP rate buckets](../backend/app/modules/email_otp/limits.py) |
| Focused verification and fixtures | [conftest.py](../backend/tests/conftest.py), [test_pending_registration.py](../backend/tests/unit/test_pending_registration.py), [test_pending_registration_postgres.py](../backend/tests/integration/test_pending_registration_postgres.py) |
| Updated unit regressions | [test_auth_api.py](../backend/tests/unit/test_auth_api.py), [test_auth_service.py](../backend/tests/unit/test_auth_service.py), [test_direct_image_upload.py](../backend/tests/unit/test_direct_image_upload.py), [test_files_api.py](../backend/tests/unit/test_files_api.py), [test_forms_api.py](../backend/tests/unit/test_forms_api.py), [test_profiles_api.py](../backend/tests/unit/test_profiles_api.py), [test_reservations_api.py](../backend/tests/unit/test_reservations_api.py), [test_trip_service.py](../backend/tests/unit/test_trip_service.py) |
| Updated integration regressions | [test_cloudinary_neon.py](../backend/tests/integration/test_cloudinary_neon.py), [test_mvp_workflow_postgres.py](../backend/tests/integration/test_mvp_workflow_postgres.py), [test_trip_api_postgres.py](../backend/tests/integration/test_trip_api_postgres.py) |
| Documentation | [API contract](API_CONTRACT.md), [database architecture](DATABASE_ARCHITECTURE_MVP.md), this report |

Phase 3B should store the continuation credential securely across app interruptions, use the status endpoint when returning to signup, and install the Safra session only after verification returns the normal token response. Handle completed status by routing to sign-in. The manual inbox check and verification UI for both roles remain pending.

## Manual verification results

Both Traveler and Agency registration flows passed using real Brevo emails
and an isolated local PostgreSQL database.

Verified resend cooldown, incorrect OTP rejection, replacement delivery,
superseded OTP rejection, successful account creation, consumed OTP rejection,
and subsequent password login with the correct authenticated role.

Duplicate email registration across roles correctly returned HTTP 409
ACCOUNT_ALREADY_EXISTS.

No production database was modified.
