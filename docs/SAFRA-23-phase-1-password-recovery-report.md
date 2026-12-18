# SAFRA-23 Phase 1 password recovery

Verified, active Traveler and Agency accounts with a Safra password can recover it by email. A successful reset revokes the account’s refresh sessions and invalidates its previously issued access tokens on their next authenticated request. The user signs in again with the new password. [GitHub issue #50](https://github.com/ayoub-ouazene/Safra/issues/50)

## Infrastructure audit

| Existing component | Phase 1 use |
| --- | --- |
| `password_reset_tokens` from Alembic `20261124_0001` | Already has a user foreign key, unique token digest, delivery channel, expiration, consumption timestamp and user/creation index. Added an ORM mapping to the existing table. |
| `users`, `user_sessions` and `auth_identities` | Use the verified email and account status for eligibility. Revoke refresh sessions in the same transaction as the password change. Preserve identity links, profiles, roles and email verification. |
| Password validation and hashing | Share the SAFRA-18 registration schema’s 6–128 Unicode code-point rule and reuse the Argon2 hasher. Spaces remain significant. |
| Brevo service and verification templates | Reuse the bounded async HTTP client, canonical address validation, and Safra’s email styling. Reset email has localized HTML and plain text in English, French and Arabic, with right-to-left layout in Arabic. |
| Email OTP rate-limit storage | Reuse PostgreSQL bucket upserts and row locks. Recovery has its own HMAC keys and counters for email, peer IP and global limits. |
| FastAPI validation and error envelope | Use the existing structured errors and redact sensitive fields from validation responses and application logging. |

## API contract

`POST /api/v1/auth/password-reset/request`

```json
{
  "email": "traveler@example.com",
  "locale": "fr-DZ"
}
```

Valid request bodies return HTTP `202` and `Cache-Control: no-store` with the same reply for eligible, unknown, ineligible and throttled addresses, including provider failures. The email is trimmed, lowercased and canonicalized with the existing authentication email validator. `locale` is optional. Regional variants use their base language and unsupported languages fall back to English. Malformed request bodies return the standard HTTP `422` validation error.

```json
{
  "message": "If the account is eligible, a password reset email will be sent."
}
```

`POST /api/v1/auth/password-reset/confirm`

```json
{
  "token": "<token copied from the email link fragment>",
  "new_password": "a new test password"
}
```

| Result | Response |
| --- | --- |
| Password changed | HTTP `204` with an empty body and `Cache-Control: no-store`. |
| Invalid, expired, used, superseded or ineligible token | HTTP `400` with `PASSWORD_RESET_TOKEN_INVALID`. |
| Invalid new password or malformed body | HTTP `422` with `REQUEST_VALIDATION_FAILED` and field locations. |
| Database failure | HTTP `503` with `DATABASE_UNAVAILABLE`. |

Confirmation issues no credentials. A GET request cannot consume a link.

## Token lifecycle and delivery

- **Admission.** Recovery looks up the canonical address and requires an existing password, a verified email, active status and an account that has not been deleted. An admitted address starts a rolling 60-second cooldown and spends a quota slot whether or not an eligible account exists. The limits are five requests per address per UTC hour, 20 per available peer IP per UTC hour, and 300 globally per UTC day. The application uses the server-provided peer address. It ignores client-supplied IP headers. Verify the peer address Vercel supplies in staging.
- **Issuance.** The service generates 32 random bytes and encodes them as a 43-character URL-safe token. PostgreSQL stores its SHA-256 digest only. Tokens expire 15 minutes after the request was admitted. The configured HTTPS origin supplies `/reset-password#token=<token>`. The fragment stays out of the HTTP request when opening the email URL. The token reaches the API only in the confirmation request body.
- **Delivery and replacement.** The request awaits Brevo acceptance in the foreground, with a 10-second provider deadline. Quota reservation commits before the provider call, and the service releases the database connection before waiting for Brevo. After acceptance, a short account-locked transaction rechecks the account and activates the new digest while consuming older tokens. Rejections, timeouts and ambiguous responses keep an existing unexpired link usable. An email that arrives after an ambiguous send or a failed database commit can contain an inactive link. A fresh request after cooldown can recover from either case.
- **Response timing.** All well-formed request outcomes wait for the same 12-second minimum measured with a monotonic clock. The shared minimum covers provider latency under normal database load. Database stalls and platform scheduling can exceed it. Vercel’s documented Python Fluid Compute duration accommodates this foreground request. Verify the resolved function duration and end-to-end timing in staging, and allow more than 12 seconds in the future mobile client. [OWASP Forgot Password Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Forgot_Password_Cheat_Sheet.html), [Vercel function limits](https://vercel.com/docs/functions/limitations)
- **Confirmation.** A PostgreSQL user-row lock serializes confirmation, token replacement and session issuance. Inside the transaction, the service rechecks the digest, eligibility and expiration, hashes the new password with Argon2, consumes the token, invalidates the remaining reset tokens and revokes all refresh sessions. Concurrent requests for the same token yield a single successful confirmation.
- **Access tokens.** Migration `20261219_0010` adds nullable `users.password_session_version`. It adds no tables. The new version is set on reset and checked against a signed JWT claim during the existing account lookup. Legacy JWTs remain valid for accounts whose version is null, subject to the existing checks. After reset, previously issued JWTs fail the next authenticated request. A request that already passed authentication before the reset can finish. Apply the migration before deploying the application code.

## Email and deployment readiness

The email explains the recovery request, includes a localized **Reset password** button and plain-text URL, gives the expiration and tells the recipient to ignore an unsolicited request. `PASSWORD_RESET_WEBSITE_ORIGIN` is the only new environment variable. Leave it empty until the trusted origin and the delivered email have been verified in staging. It accepts a bare HTTPS origin, with an optional port and trailing slash. The application's request host plays no part in link generation.

Recovery messages send Brevo `contactPixelTrackingConsent: false` and `removeTrackingPixel: true`. Brevo handling depends on account settings and plan. The pixel flag controls open tracking. Before enabling recovery, inspect a staging email’s actual button target and confirm the first URL uses the configured Safra origin and retains the fragment. Work with the account owner to disable transactional click tracking if the provider rewrites the URL. The tests verify the submitted message. Inbox rendering, provider rewriting and Android link transport still need staging verification. [Brevo tracking consent settings](https://help.brevo.com/hc/en-us/articles/37114679474706-About-email-tracking-pixels-and-the-CNIL-recommendation-in-Brevo), [Brevo on link redirects](https://help.brevo.com/hc/en-us/articles/209421325-Why-is-the-URL-of-my-links-different-from-what-I-have-chosen), [Brevo transactional API](https://developers.brevo.com/reference/send-transac-email)

A separate password-changed security email is deferred. It would provide an account-owner alert after the reset commits. Phase 1 sends the reset link only. Expired token rows and rate buckets follow the existing retention behavior and remain in PostgreSQL until an operational cleanup is introduced. If a future email-change flow updates a verified address, it should invalidate outstanding reset tokens in the same transaction.

## Verification

Tests ran in Conda `cms` against disposable PostgreSQL 17 databases on `127.0.0.1`. Brevo and Firebase used test doubles. The run used test-only credentials.

| Check | Result |
| --- | --- |
| Focused recovery, auth, OTP, email and schema tests | **227 passed.** Coverage includes digest storage, both roles, ineligible accounts, cooldown, quota isolation, provider failure, transactional rollback and races with confirmation, replacement, login and refresh. |
| Full backend suite | **320 passed, 1 skipped.** The run included the PostgreSQL parallel form-edit test. The live Cloudinary test skipped because its credentials were disabled. Existing Firebase push tests emitted three `Message.token` deprecation warnings. |
| Alembic migration | Upgraded from an empty database to `20261219_0010`, downgraded to `20261219_0009` and upgraded again. The migrated public schema smoke test passed. |
| Static checks | Ruff lint passed for all changed Python files. Ruff formatting passed for the new Python files and updated auth module. Python compilation and `git diff --check` passed. |
| Manual HTTP sequence | Passed against Uvicorn on loopback with a mocked inbox. Eligible and unknown requests both took **12.01 seconds** in this run. Confirmed one-time use, old password and session rejection, and sign-in with the new password. |

## Manual loopback verification with mocked delivery

Create an empty disposable PostgreSQL database named `safra_reset_manual` on your local instance. From `C:\Ayyoub\Safra\backend` in PowerShell, set both database URLs to that instance and set test-only signing and Brevo values. Use the local database role and port you created. The server wrapper below checks the database name and host before import and intercepts every recovery email in process.

```powershell
conda activate cms
$env:DATABASE_URL = 'postgresql+psycopg://local_role:local_password@127.0.0.1:5432/safra_reset_manual'
$env:MIGRATION_DATABASE_URL = $env:DATABASE_URL
$env:SECRET_KEY = 'manual-only-signing-key-use-a-random-local-value'
$env:BREVO_API_KEY = 'mock-only'
$env:BREVO_SENDER_EMAIL = 'sender@example.com'
$env:BREVO_SENDER_NAME = 'Safra'
$env:PASSWORD_RESET_WEBSITE_ORIGIN = 'https://safra.example.com'
python -m alembic upgrade head
```

Save the following as `secrets/safra23_manual.py` under `backend`. The script seeds one disposable verified Traveler on first run. The ignored `secrets` directory holds the mock inbox.

```python
import os
from datetime import UTC, datetime
from pathlib import Path

import httpx
from sqlalchemy import select
from sqlalchemy.engine import make_url

url = make_url(os.environ["DATABASE_URL"])
if url.host != "127.0.0.1" or url.database != "safra_reset_manual" or url.query:
    raise SystemExit("Use the disposable loopback database safra_reset_manual.")

from app.core.config import get_settings
from app.core.security import hash_password
from app.db.models import User
from app.db.session import SessionLocal
from app.main import app
from app.modules.auth.password_reset import PasswordResetService
from app.modules.auth.router import get_password_reset_service
from app.modules.email.service import BrevoEmailService

email = "traveler@example.com"
inbox = Path(__file__).with_name("safra23_mock_inbox.json")

with SessionLocal.begin() as db:
    if db.scalar(select(User.id).where(User.email == email)) is None:
        db.add(User(
            account_type="traveler", account_status="active", email=email,
            email_verified_at=datetime.now(UTC),
            password_hash=hash_password("old-local-password"),
        ))

def accept(request):
    inbox.write_bytes(request.content)
    return httpx.Response(201, json={"messageId": "<local-mock@example.com>"})

settings = get_settings()
mailer = BrevoEmailService(settings, transport=httpx.MockTransport(accept))
recovery = PasswordResetService(settings, SessionLocal, mailer=mailer)
app.dependency_overrides[get_password_reset_service] = lambda: recovery
```

Run `python -m uvicorn --app-dir secrets safra23_manual:app --host 127.0.0.1 --port 8004`. In a second PowerShell terminal in `backend`, sign in with `old-local-password` and save the returned credentials in a variable. Execute the recovery requests against the same loopback server.

```powershell
$auth = 'http://127.0.0.1:8004/api/v1/auth'
$old = Invoke-RestMethod -Method Post -Uri "$auth/login" -ContentType 'application/json' `
  -Body '{"email":"traveler@example.com","password":"old-local-password"}'
Invoke-RestMethod -Method Post -Uri "$auth/password-reset/request" -ContentType 'application/json' `
  -Body '{"email":"traveler@example.com","locale":"fr-DZ"}'
$mail = Get-Content -Raw -Encoding utf8 secrets/safra23_mock_inbox.json | ConvertFrom-Json
$token = [regex]::Match($mail.textContent, '#token=([A-Za-z0-9_-]{43})').Groups[1].Value
$confirmation = @{ token = $token; new_password = 'new-local-password' } | ConvertTo-Json
(Invoke-WebRequest -Method Post -Uri "$auth/password-reset/confirm" -ContentType 'application/json' `
  -Body $confirmation).StatusCode
```

Expect `204`. Confirm that the same request now returns `400`, that the old password and `$old.refresh_token` return `401` on login and refresh respectively, and that the old bearer token returns `401` on `GET /session`. Sign in with the new password and verify `GET /session` succeeds with its bearer token. Request a reset for an unknown email and check that the confirmation is identical and the mock inbox stays unchanged. Stop the local server when finished.

## Modified files

| Area | Files |
| --- | --- |
| API contracts and recovery service | `backend/app/modules/auth/password_reset.py`, `router.py`, `schemas.py` |
| Session issuance and JWT validation | `backend/app/modules/auth/service.py`, `backend/app/core/security.py`, `dependencies.py` |
| Schema mapping and migration | `backend/app/db/models_password_reset.py`, `models.py`, `backend/alembic/versions/20261219_0010_password_session_version.py` |
| Brevo payload and copy | `backend/app/modules/email/password_reset_template.py`, `schemas.py`, `service.py` |
| Deployment configuration | `backend/app/core/config.py`, `backend/.env.example` |
| Verification | `backend/tests/integration/test_password_reset_postgres.py`, `backend/tests/unit/test_password_reset_configuration.py`, `test_email_service.py` |
