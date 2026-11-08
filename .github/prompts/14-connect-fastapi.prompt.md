# Prompt 14 — Connect Traveler Features to FastAPI

Integrate one feature at a time using `docs/API_CONTRACT.md`. Do not replace all fake repositories at once. Start with auth, then public trip discovery, trip detail/form, reservation submission, reservation history, announcements and notifications.

Configure Dio base URL by environment, safe logging, auth interceptor, refresh-token rotation handling and stable API error mapping. Do not store tokens in SharedPreferences. Use idempotency for reservation submission. Map API DTOs into domain/UI models. Keep local cache refresh policies in repositories.

Do not connect Flutter directly to Neon. File uploads use FastAPI-signed Cloudinary uploads; never expose the Cloudinary secret to Flutter, and keep public trip images distinct from private reservation attachments. Do not add payment or post-MVP endpoints. For every endpoint, record request/response shape and add repository tests using mocked HTTP. Report any API contract mismatch and update docs only after agreement.
