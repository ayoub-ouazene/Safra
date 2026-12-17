# SAFRA-2 Phase 2 OTP service report

Phase 2 adds persistent email verification challenges, secure resends, and single-use verification. The service sends localized messages through the approved Phase 1 Brevo adapter. The work is local on `feature/s2-email-verification`, based on Phase 1 commit `16bb9b3`. Public endpoints, account verification fields, registration and login changes, and Flutter integration belong to later work.

## Architecture and service interfaces

Construct `EmailOtpService(settings, sessions)` with the existing Pydantic settings and a SQLAlchemy session factory. The default mailer is `BrevoEmailService`. Tests can supply a mailer and a clock. The service uses the project's SQLAlchemy metadata and isolates the OTP mappers so the standalone command can run without loading the other domains.

| Operation | Interface | Result |
| --- | --- | --- |
| Issue | `await service.issue(target, locale="en", trusted_ip=None)` | `OtpReceipt` with the challenge UUID, expiry, next resend time, and provider acceptance state |
| Resend | `await service.resend(challenge_id, target, locale="en", trusted_ip=None)` | Receipt for a replacement in the same verification window |
| Verify | `service.verify(challenge_id, target, code, trusted_ip=None, on_verified=None)` | Internal `VerifiedEmail` after consumption commits |

`OtpTarget` pairs a normalized email with a trusted purpose. The registration purpose supports an optional server-owned pending registration ID. The email-change purpose requires a trusted account UUID. Phase 3 will resolve these identifiers from server state and a trusted request context. The service validates address syntax with the Phase 1 helper and applies Safra's lowercase convention. It accepts a parsed IP address when supplied and never reads forwarding headers. The existing template supplies English, French, and Arabic, including its locale fallback and Arabic layout.

## Lifecycle and delivery

1. Issue validates the target and configuration. In a database transaction it locks the verification scope, checks available quota, creates a UUIDv4 challenge, stores its digest and expiry, and commits the pending row and quota increments together.
2. After commit, the service renders the email and awaits Brevo. The synchronous database work runs in worker threads on async send paths. Each Brevo submission has one attempt.
3. A separate transaction records the provider outcome only if the row is still pending and has not been superseded.
4. Verification requires a matching challenge, email, purpose, and trusted context. It checks expiry, the current secret, delivery state, and the remaining attempt budget. Incorrect guesses, including malformed codes for a matched usable challenge, commit their counters before the service reports failure. A correct code commits consumption once.

| Delivery state | When it applies | Usable for verification |
| --- | --- | --- |
| `pending` | Persistence committed and a provider outcome has yet to be recorded. An interrupted request can leave this state in place. | No. A known challenge can be resent after cooldown. |
| `accepted` | Brevo acknowledged the submission. | Yes, within the verification window and remaining attempts. |
| `failed` | Local send configuration failed or Brevo explicitly rejected the submission, including authentication errors and HTTP 429. | No. A known challenge can be resent after cooldown. |
| `uncertain` | A timeout, connection or protocol failure, provider 5xx, or malformed response left acceptance unknown. | Yes. A recipient who received the message can use the code, or request a resend after cooldown. |

Failed and uncertain sends raise service errors with an internal receipt so the workflow can use the challenge ID and cooldown. Quota remains charged in both cases. A crashed request can leave a pending challenge whose receipt never reached the caller. If the caller knows its ID, resend can recover it after cooldown. Otherwise the caller must wait for the existing window to expire. Provider acceptance makes no claim about inbox delivery.

A resend supersedes the current row and creates a replacement in the same transaction. It carries over the original expiry, maximum attempts, and failed-attempt count. The service rejects random draws that match any previous code in that verification window by recomputing the candidate against the prior digests. Replacements use the remaining time in the email, rounded up to whole minutes. The stored expiry controls actual verification. A failed replacement leaves the original superseded. A further resend uses the replacement ID and is subject to the same limits. A delayed provider acknowledgement cannot reactivate a superseded row.

## Code and digest protection

Codes use `secrets.randbelow(1_000_000)` and stay as six-digit strings, including leading zeros. The raw code exists temporarily in memory to compute the digest and render the email. The database stores a 32-byte HMAC-SHA256 digest, and verification uses `hmac.compare_digest`.

The HMAC input is the ASCII encoding of a compact JSON array containing `["safra/email-otp/code/v1", challenge_uuid, normalized_email, purpose, context_kind_or_null, context_uuid_or_null, code]`. UUIDs use their canonical string form. The domain label versions the format and separates the code digest from the derived key tag and rate keys. The tag is the first 16 bytes of a separate HMAC and identifies challenges minted with the active secret. Rotation invalidates outstanding codes and resends from the old key. The existing scope remains occupied until expiry. Rotation also starts new recipient, context, and IP buckets because those keys are secret-derived. The global issuance bucket survives rotation. Use a coordinated secret rotation across instances.

The dedicated `EMAIL_OTP_SECRET` is loaded as `SecretStr` and excluded from settings representations and serialization. Generate it from at least 32 random bytes. The service rejects values under 32 bytes, obvious low-diversity values, whitespace, and values reused from the configured JWT or Brevo keys. These checks cannot measure the entropy of an arbitrary secret. OTP configuration is validated when the service is used, allowing the rest of the backend to start with missing or malformed OTP configuration. Storage errors are converted to safe service errors without exposing SQL parameters, credentials, digests, or raw provider errors.

The design uses email to confirm control of an address. NIST treats email address confirmation separately from out-of-band authentication and describes single use and cumulative limits for short secrets. [NIST SP 800-63B](https://pages.nist.gov/800-63-4/sp800-63b.html)

## Rate limits and retention

| Setting | Default | Valid range and scope |
| --- | ---: | --- |
| `EMAIL_OTP_EXPIRY_MINUTES` | 10 | 1–15 minutes from the original issue |
| `EMAIL_OTP_RESEND_COOLDOWN_SECONDS` | 60 | 30–600 seconds, shorter than the original expiry |
| `EMAIL_OTP_MAX_ATTEMPTS` | 5 | 1–10 failed attempts across the challenge and all its replacements |
| `EMAIL_OTP_ISSUE_LIMIT_PER_HOUR` | 5 | 1–20 per normalized email and independently per trusted account or registration ID |
| `EMAIL_OTP_ISSUE_IP_LIMIT_PER_HOUR` | 20 | 1–300 per trusted IP |
| `EMAIL_OTP_ISSUE_GLOBAL_LIMIT_PER_DAY` | 300 | 1–10,000 across all recipients and purposes |
| `EMAIL_OTP_FAILURE_LIMIT_PER_HOUR` | 5 | 1–30 failed guesses per normalized email and independently per trusted account or registration ID |
| `EMAIL_OTP_FAILURE_IP_LIMIT_PER_HOUR` | 30 | 1–300 failed guesses per trusted IP |

The service uses fixed UTC hour and day windows. Lower identity limits constrain targeted guessing and repeated mail, while the broader IP limits allow some shared-address traffic. The global cap limits provider exposure and can be adjusted to the Safra account's allowance. Issuance and replacements are charged once they commit, regardless of delivery outcome. Failure buckets count bad guesses only after the opaque ID and expected context match an otherwise usable challenge. Phase 3 can add a perimeter limit for requests with nonexistent IDs. Attempts can resume in a new window without permanently locking a user's account. Fixed windows permit adjacent bursts at their boundary.

Retain expired challenge rows and closed rate buckets for a proposed 24-hour grace period, then remove them in bounded maintenance batches. The expiry and window-end indexes support those deletions. Keeping the full challenge lineage past expiry protects duplicate-code detection throughout the live window. Scheduling cleanup is future operational work, and this phase adds no cron job.

## Database and concurrency

Alembic revision `20261217_0007` follows `20261207_0006`. `email_otp_challenges` stores the bound context, digest, lifecycle timestamps, delivery state, and attempts. Its partial unique index permits one current row per verification scope, and lineage and expiry indexes support lookup and retention. `email_otp_rate_buckets` uses the bucket key and UTC window end as its primary key. Downgrade removes the two OTP tables and their indexes. [Database architecture](DATABASE_ARCHITECTURE_MVP.md)

PostgreSQL uses transaction-scoped advisory locks derived from the stable context key, with the partial unique index as a database backstop. Bucket upserts acquire row locks in a consistent order, so different challenge scopes share quotas without lost updates. The design uses PostgreSQL's normal Read Committed isolation. SQLite uses an immediate write transaction for local verification. The separate delivery update has an explicit pending-and-current predicate. No database transaction spans the Brevo network call. [PostgreSQL explicit locking](https://www.postgresql.org/docs/current/explicit-locking.html) · [PostgreSQL transaction isolation](https://www.postgresql.org/docs/current/transaction-iso.html) · [SQLite isolation](https://sqlite.org/isolation.html)

`verify` owns the transaction. Phase 3 can pass a synchronous internal `on_verified(db, result)` callback that writes the verified account or registration state after the challenge is consumed in that transaction. The callback should use the supplied session, acquire any account locks after the OTP locks, and leave commit and rollback to the service. A callback error rolls back consumption and the account write together. Async routes should run the synchronous verification call in a worker thread.

## Errors and Phase 3 integration

`EmailOtpError.code` distinguishes `CONFIGURATION_ERROR`, `INVALID_REQUEST`, `INVALID_CHALLENGE`, `INVALID_CODE`, `EXPIRED`, `CONSUMED`, `INVALIDATED`, `CHALLENGE_ACTIVE`, `ATTEMPTS_EXHAUSTED`, `RESEND_COOLDOWN`, `RATE_LIMITED`, `DELIVERY_FAILED`, `DELIVERY_UNCERTAIN`, and `PERSISTENCE_ERROR` under the `EMAIL_OTP_` prefix. Cooldown and quota errors carry a retry duration. The internal result contains the server-validated context. The service never accepts a client-controlled verification success flag.

Phase 3 should resolve the trusted registration or account context before calling the service, choose a verified source for client IP, and apply account changes through the atomic callback. A proposed public mapping is a uniform issue response that avoids disclosing account existence, a generic invalid-or-expired verification response for mismatches, stale rows, replay, and exhausted challenges, a neutral HTTP 429 with `Retry-After` where disclosure is safe, and a generic service-unavailable response for infrastructure failures. Keep provider diagnostics and receipts internal and return only the fields needed to continue a legitimate challenge.

The locally tracked `origin/feature/OAuth` branch lists the same previous migration head and no additional revision. If OAuth adds a revision from `20261207_0006`, coordinate merge order and either rebase the still-unreleased child revision or add an Alembic merge revision. Re-run `alembic heads` and verify the final flow on an isolated database. The configuration file and environment example are the shared files most likely to overlap with OAuth. Provider identity, account linking, and Google's verified-email claim remain decisions for later authentication integration.

## Files

| File | Change |
| --- | --- |
| [backend/app/core/config.py](../backend/app/core/config.py), [backend/.env.example](../backend/.env.example) | OTP settings, defaults, and secret handling |
| [backend/app/modules/email/service.py](../backend/app/modules/email/service.py) | Reusable address validation and Brevo configuration preflight |
| [backend/app/db/models_email_otp.py](../backend/app/db/models_email_otp.py) | Challenge and rate bucket models |
| [backend/alembic/versions/20261217_0007_email_otp.py](../backend/alembic/versions/20261217_0007_email_otp.py) | Upgrade and downgrade |
| [backend/app/modules/email_otp/contracts.py](../backend/app/modules/email_otp/contracts.py) | Internal target, receipt, result, delivery states, and error contract |
| [backend/app/modules/email_otp/security.py](../backend/app/modules/email_otp/security.py) | Settings validation, scope binding, secure generation, and HMAC protection |
| [backend/app/modules/email_otp/limits.py](../backend/app/modules/email_otp/limits.py) | Persistent rate buckets and trusted IP normalization |
| [backend/app/modules/email_otp/service.py](../backend/app/modules/email_otp/service.py) | Issue, resend, verify, delivery state, and transactions |
| [backend/scripts/exercise_email_otp.py](../backend/scripts/exercise_email_otp.py) | Explicit local demonstration using the actual OTP and Brevo services |
| [backend/tests/unit/test_email_otp_service.py](../backend/tests/unit/test_email_otp_service.py) | Mocked lifecycle, provider, privacy, and rollback tests |
| [backend/tests/integration/test_email_otp_postgres.py](../backend/tests/integration/test_email_otp_postgres.py) | Isolated PostgreSQL concurrency tests |
| [docs/DATABASE_ARCHITECTURE_MVP.md](DATABASE_ARCHITECTURE_MVP.md), this report | Schema reference, verification, and handoff |

## Automated verification

| Check | Result |
| --- | --- |
| Focused OTP suite | 40 passed |
| Existing Phase 1 email suite | 40 passed |
| Full backend unit suite | 182 passed with five existing dependency deprecation warnings |
| PostgreSQL 17.12 concurrency suite | 7 passed on a temporary loopback instance |
| PostgreSQL migration | Full upgrade to head, OTP downgrade, and re-upgrade passed on an isolated database |
| SQLite migration and local command | Isolated upgrade, downgrade, and re-upgrade passed. The CLI opened and quit without sending. |
| Ruff / formatting | Changed files passed lint. Repository baseline remained at 215 findings. |
| `git diff --check` | Passed |

The PostgreSQL suite exercises concurrent issuance, the global quota across different scopes, concurrent resends, correct-code single use, failed-attempt accounting, verification racing a resend, and a delayed delivery update after supersession. The broader Neon and Cloudinary integration suites were outside this local verification and were skipped to keep testing away from shared services. Live Brevo delivery for an OTP challenge remains pending the manual inbox test.

## Manual test from PowerShell

Use the existing virtual environment and the configured credentials in the ignored `backend/.env`. The commands create a fresh SQLite file with just the OTP migration. Stamping the previous revision here is only for the fresh SQLite file because the historic schema uses PostgreSQL-specific DDL.

```powershell
Set-Location 'C:\Ayyoub\Safra\backend'
$otpDb = Join-Path ([System.IO.Path]::GetTempPath()) ("safra-otp-manual-" + [Guid]::NewGuid().ToString('N') + ".sqlite3")
$savedMigrationUrl = $env:MIGRATION_DATABASE_URL
try {
    $env:MIGRATION_DATABASE_URL = 'sqlite+pysqlite:///' + $otpDb.Replace('\', '/')
    ..\.venv\Scripts\python.exe -m alembic stamp 20261207_0006
    if ($LASTEXITCODE -ne 0) { throw 'Could not seed the isolated migration revision' }
    ..\.venv\Scripts\python.exe -m alembic upgrade 20261217_0007
    if ($LASTEXITCODE -ne 0) { throw 'Could not apply the isolated OTP migration' }
} finally {
    $env:MIGRATION_DATABASE_URL = $savedMigrationUrl
}
..\.venv\Scripts\python.exe -m scripts.exercise_email_otp --database $otpDb --locale en
```

1. Enter your test inbox address and select `issue`. Open the received email and keep the code for the resend test.
2. Select `verify` and enter a different six-digit code. Then select `resend` immediately to see the cooldown if the 60 seconds have yet to elapse.
3. After cooldown, select `resend` and check for a new message. Select `verify-previous` and enter the original code to see the supersession error.
4. Select `verify` with the new code, then repeat it to confirm replay rejection. Select `quit` when finished. Repeat the command with `--locale fr` or `--locale ar` to exercise the other languages.

The script sends only on `issue` or `resend`. It uses hidden code input in an interactive terminal and displays safe status and cooldown messages.

## Reproduce the PostgreSQL checks

Use a local PostgreSQL instance and the local test role's normal password mechanism, such as a PostgreSQL passfile. Create a disposable database whose name starts with `safra_otp_test_`. The test suite creates and removes a separate schema for each test.

```powershell
Set-Location 'C:\Ayyoub\Safra\backend'
createdb -h 127.0.0.1 -U postgres safra_otp_test_phase2
$env:SAFRA_OTP_TEST_POSTGRES_URL = 'postgresql+psycopg://postgres@127.0.0.1:5432/safra_otp_test_phase2'
$env:MIGRATION_DATABASE_URL = $env:SAFRA_OTP_TEST_POSTGRES_URL
..\.venv\Scripts\python.exe -m alembic upgrade head
..\.venv\Scripts\python.exe -m alembic downgrade 20261207_0006
..\.venv\Scripts\python.exe -m alembic upgrade head
..\.venv\Scripts\python.exe -m pytest -q tests/integration/test_email_otp_postgres.py
```
