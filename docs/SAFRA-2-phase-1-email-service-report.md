# SAFRA-2 Phase 1 implementation report

Phase 1 adds a reusable async Brevo email service, a Safra verification template in English, French, and Arabic, and a local command for sending a demonstration email. The work is on `feature/s2-email-verification`, based on `23fadea`. Live delivery remains pending a manual inbox check.

## Architecture and configuration

The new `app.modules.email` module follows the backend's service layout. Its constructor takes the existing Pydantic `Settings` object, so future callers can supply `get_settings()` and tests can supply isolated settings and a mock transport. Each submission uses a short-lived HTTPX async client. HTTPX moved from the test extra to the runtime dependencies so the same client is available in a runtime-only install. The module requires no FastAPI startup hook or Vercel configuration changes.

| Environment variable | Purpose |
| --- | --- |
| `BREVO_API_KEY` | Restricted transactional API key. Stored as `SecretStr` and excluded from settings representations and serialization. |
| `BREVO_SENDER_EMAIL` | Sender address verified in Brevo. The service checks its syntax before sending. |
| `BREVO_SENDER_NAME` | Sender name shown in the inbox. The service requires a nonblank value. |

The existing settings loader reads local values from the ignored `backend/.env` when run from `backend`, and reads environment variables in the deployed runtime. Brevo fields are optional at application startup. The service checks them when email is requested. The settings example documents the three Brevo fields and reserves the OTP variables for Phase 2.

## Service interface and Brevo contract

`await BrevoEmailService(settings).send(recipient_email=..., content=..., recipient_name=...)` takes a single address, an optional display name, and an `EmailContent` with a subject, HTML body, and plain-text body. Recipient and sender addresses are validated locally without DNS lookups. The sender is resolved from configuration. The generic interface can carry any transactional message.

The service posts JSON to `https://api.brevo.com/v3/smtp/email` with the `api-key` request header and JSON content and accept headers. The body contains `sender`, `to`, `subject`, `htmlContent`, and `textContent`. A `201` response with a nonblank `messageId` returns `EmailAcceptance.message_id`. This receipt records provider acceptance. Inbox delivery requires a separate check. [Brevo transactional email API](https://developers.brevo.com/reference/send-transac-email)

The connect timeout is 3 seconds. Read, write, and connection-pool waits each have a 5-second timeout. A 10-second deadline bounds the network exchange. Each call makes one attempt and declines redirects. A timeout, interrupted connection, or malformed success response can leave provider acceptance uncertain. A later workflow should decide whether to send again and account for possible duplicate messages.

| Failure | `EmailDeliveryError.code` |
| --- | --- |
| Missing or invalid Brevo configuration | `EMAIL_CONFIGURATION_ERROR` |
| Invalid recipient address or display name | `EMAIL_INVALID_RECIPIENT` |
| Connection or HTTP transport failure | `EMAIL_NETWORK_ERROR` |
| HTTP timeout or total deadline | `EMAIL_TIMEOUT` |
| Provider HTTP 401 or 403 | `EMAIL_PROVIDER_AUTH_ERROR` |
| Provider HTTP 429 | `EMAIL_RATE_LIMITED` |
| Other provider HTTP 4xx | `EMAIL_PROVIDER_REJECTED` |
| Provider HTTP 5xx | `EMAIL_PROVIDER_UNAVAILABLE` |
| Unexpected status, malformed response, or missing receipt identifier | `EMAIL_INVALID_PROVIDER_RESPONSE` |

The exception exposes a fixed message, a stable code, and a numeric provider status when the service classifies an HTTP response. Error bodies are ignored and raw transport exceptions are left out of the error chain. The service emits no payload logs, and message content is suppressed from object representations. The provider receives the recipient address and message bodies to send the email. [Brevo API status codes](https://developers.brevo.com/docs/how-it-works) · [Brevo rate limits](https://developers.brevo.com/docs/api-limits)

## Verification template

`render_verification_email(code=..., expiry_minutes=..., locale=...)` renders the supplied code as text, preserving leading zeros. The subject, reason for the email, expiry, warning against sharing, guidance for unrequested emails, and Safra footer are localized in `en`, `fr`, and `ar`. Regional codes use their base language, and unsupported locales fall back to English. The same copy is included in both HTML and plain text.

The HTML uses a text-based Safra heading, the app's teal and sage palette, responsive tables, and inline styles. Arabic uses RTL layout with a separately directed LTR code. Dynamic HTML text is escaped. The template displays the supplied values and leaves the code lifecycle to Phase 2.

## Files

| File | Change |
| --- | --- |
| [backend/app/core/config.py](../backend/app/core/config.py) | Optional Brevo settings and API key handling |
| [backend/.env.example](../backend/.env.example) | Safe configuration examples and reserved OTP settings |
| [backend/pyproject.toml](../backend/pyproject.toml) | HTTPX runtime dependency |
| [backend/app/modules/email/schemas.py](../backend/app/modules/email/schemas.py) | Shared message content type |
| [backend/app/modules/email/service.py](../backend/app/modules/email/service.py) | Async submission, response handling, and error contract |
| [backend/app/modules/email/templates.py](../backend/app/modules/email/templates.py) | Localized HTML and plain-text verification template |
| [backend/scripts/send_test_email.py](../backend/scripts/send_test_email.py) | Explicit local demonstration command |
| [backend/tests/unit/test_email_service.py](../backend/tests/unit/test_email_service.py) | Mocked transport, configuration, timeout, and failure tests |
| [backend/tests/unit/test_email_templates.py](../backend/tests/unit/test_email_templates.py) | Localization, expiry, direction, leading zeros, and escaping tests |
| [docs/SAFRA-2-phase-1-email-service-report.md](SAFRA-2-phase-1-email-service-report.md) | Implementation and verification report |

## Automated verification

| Check | Result |
| --- | --- |
| Focused email service and template tests | 40 passed. Brevo traffic used HTTPX mock transport. |
| Full backend unit suite | 142 passed with isolated SQLite and blank Brevo settings, including API foundation and authentication tests. |
| Ruff on changed Python files | Passed. |
| `ruff check backend --statistics` | 215 existing findings, with the same counts by rule as the baseline. |
| `git diff --check` | Passed. |
| `python -m scripts.send_test_email --help` | Passed and listed all three locales. |

The full unit suite reported five dependency deprecation warnings from Starlette, pytest-asyncio, and Firebase. Automated verification used mocked Brevo requests. The manual inbox check covers live delivery and rendering in email clients.

## Manual email delivery from PowerShell

Run these commands with the project's virtual environment installed and the existing Brevo values configured in `backend/.env`. Each invocation submits one real email to the entered test inbox.

```powershell
Set-Location 'C:\Ayyoub\Safra\backend'
$recipient = Read-Host 'Enter your test inbox address'
..\.venv\Scripts\python.exe -m scripts.send_test_email --to $recipient --locale en
..\.venv\Scripts\python.exe -m scripts.send_test_email --to $recipient --locale fr
..\.venv\Scripts\python.exe -m scripts.send_test_email --to $recipient --locale ar
```

The script prefixes each subject with `[DEMO]` and uses `012345` with a ten-minute display expiry. Check the received subjects, code, expiry, and Arabic direction, and inspect the plain-text part if your client allows it. The command prints either provider acceptance or a safe service error and returns a nonzero exit code on failure.

## Phase 2 integration and Google OAuth

After review, the Phase 2 OTP service can generate and persist the challenge, resolve the recipient locale, render the supplied code with the configured expiry, and await the delivery service. Phase 2 will need to define how an ambiguous submission affects resends and invalidation while keeping the public response separate from provider details. Later authentication and Flutter integration can call that OTP service.

Phase 1 has no direct file overlap with authentication routes, account models, or migrations. The shared files touched are `backend/app/core/config.py`, `backend/.env.example`, and `backend/pyproject.toml`. If Google OAuth adds settings or dependencies there, retain both sets of declarations when merging. Google account linking and any use of Google's verified-email claim remain decisions for authentication integration.
