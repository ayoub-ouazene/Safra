# SAFRA Sprint 2 authentication integration

The integration branch `integration/s2-authentication` combines SAFRA-2 at `099a173` with SAFRA-1 at `6a0dab8` from PR #27. The non-fast-forward merge remains open and uncommitted. The merge base is `23fadea`.

## Merge resolutions

| Area | Resolution |
| --- | --- |
| FastAPI routes and schemas | Kept the `202` email registration start routes and continuation endpoints. Added the Google exchange and role registration routes and the optional Google proof on password login. Both signup methods use the same role-specific field schemas. |
| Accounts, sessions and users | Kept the Phase 3A account creation transaction and mapped `users.email_verified_at` alongside the nullable password and Google identity relationship. Both paths share profile and session creation. The password and Google linking routes preserve existing credentials and role checks. |
| Flutter forms and routing | Kept the verification route, pending registration recovery, Back behavior and the completion message. Merged the OAuth method and role selectors, Google-prefilled forms and password linking into the same GoRouter session gate. |
| Dio, Riverpod and Firebase | Login, Google registration and linking use the queued session write that Phase 3B introduced. Firebase cleanup follows attempt cancellation and the session gate. FCM registration continues to follow the Safra session. |
| Localization and tests | Merged the English, French and Arabic source strings and regenerated the Flutter bindings. Google form errors use localized field labels and an LTR email and phone display. The test fixtures use mocked Firebase delivery, mocked Brevo, normalized phone inputs and the configured offline cache namespace. |

## Authentication and security decisions

**Email/password.** Both existing `POST /auth/register/{role}` endpoints start a pending registration. Only successful Brevo OTP verification can create the permanent account, mark its mailbox verified and issue Safra tokens. Verification consumes the challenge and creates the account, role profile and session in a single transaction. Old mobile clients receive the same pending response and need an OTP-capable client to complete signup.

**Google signup.** Firebase Admin verifies the configured project's Firebase ID token and checks revocation and disabled-user state. It requires a verified email and the Google sign-in provider. A new Gmail identity can create either role directly, with the provider-confirmed address recorded as verified. Agency approval still starts as `unverified`. A Google account with an external address can first register with a Safra password and OTP, then sign in through Google and confirm its Safra password to link. The Firebase ID token alone does not establish the Google OpenID Connect hosted-domain claim, so this integration uses the OTP path for Workspace addresses too. Google may have verified an external address when its account was created, before mailbox ownership changed. [Google email ownership guidance](https://developers.google.com/identity/sign-in/android/backend-auth) · [Firebase token verification](https://firebase.google.com/docs/auth/admin/verify-id-tokens)

**Linking and duplicate accounts.** An email match can prompt for the existing Safra password. Creating a link requires that password, an active account and matching verified provider evidence, with Safra mailbox proof required for external email addresses. Both signup paths canonicalize the email and share PostgreSQL's case-insensitive unique email index. The known account and identity constraints map to conflicts even when both requests pass the application precheck. Traveler account phones are unique. Agency public contact phones can be shared. Historical and soft-deleted account rows continue to occupy their email address.

**Changed Google email.** An established Firebase UID resolves to the same Safra account even when Google returns a different address, including an address already used by another Safra account. Login keeps the existing Safra email and verification date. It creates no new link and grants no access to any matching account. Safra has no self-service login-email change in this integration. If a change is needed, use the support procedure below.

**Late responses and logout.** The Flutter authentication attempt is tied to the active route and the current session generation. The secure token queue checks both before and after storage. A superseded write is rejected or cleared before it can publish an authenticated session. Returned refresh credentials for abandoned sessions are revoked on a best-effort basis. Native account selection and cleanup run in order, so an older cancellation cannot clear a newer Google selection. Guest startup, explicit logout and session invalidation clear native authentication when applicable. Safra refresh rotation, offline restoration and logout use the common session path.

**Initialization and errors.** Failed Google Sign-In initialization can retry in the same app process. The backend treats malformed or unavailable Firebase credentials as service unavailable. Google signup validation presents localized labels for recognized fields. Unknown database integrity failures still surface through the normal backend error handling.

## Account recovery

1. Preserve historical account access through the existing Safra password or linked Google UID. A verified mailbox claimant who lacks a Safra password or established link should go through support. A claim based only on a matching address must confer no access to the existing account.
2. For reconciliation, require fresh proof of control of the established Safra account through the password or reauthentication of the existing Google link. Separately send a single-use Safra verification code to the proposed address. Check that the canonical email is available before approving an update. Record the evidence and decision, apply the change through an audited administrative procedure, and revoke existing Safra refresh sessions when appropriate. Email proof alone must confer no access to account data, reservations or Agency privileges.
3. If the requester proves only mailbox ownership, keep the historical account and its data protected. Resolve competing claims through support with independent evidence of account control, especially for accounts with reservations or Agency access. Any address release requires an audited decision and a valid recovery address for the established account. Keep both accounts separate if ownership remains unresolved.

## Alembic

```text
20261207_0006
├── 20261215_0007 (Google identities)
└── 20261217_0007 (OTP) → 20261218_0008 (pending registrations)
    Both branches join at 20261219_0009 (single head)
```

The merge revision joins the branches without further schema changes. The schema retains `auth_identities`, `email_otp_challenges`, `email_otp_rate_buckets`, `pending_registrations` and the existing `users.email_verified_at`. There is no verification timestamp backfill. OAuth downgrade now emits PostgreSQL SQL and restores the password `NOT NULL` constraint before dropping identities. Google-only accounts prevent that downgrade. For a rollback after Google signup is enabled, prefer a forward fix that retains identities and Google-only access.

## Android signing

The release Gradle task retains the shared team keystore and requires populated local `mobile/android/key.properties` and an existing keystore. Git ignores `key.properties`, `*.jks` and `*.keystore`. No local signing properties were present in this checkout. The public certificate of the existing team keystore was read without using or disclosing credentials. No release build or installation was performed. [Shared signing setup](../mobile/android/RELEASE_SIGNING.md)

| Certificate | SHA-1 | SHA-256 |
| --- | --- | --- |
| Repository APKs at `7cf5c2d`, `00ee960` and `71e9243` | `69584C9EF39BA048A349E4DC2E5A72B0006906EB` | `CE93B6F69015A318C0B864D1532809153EBBB8411AA87EE40777C1E4946B9B15` |
| Team release certificate | `A97706B9707CA43D874A2C1E39B08F98A1C1F3B6` | `D46702D2401CD3F4CC67BA8150783D0EEB314C3FF9B674E00786DEA0F51410C0` |

All three historical APKs have package `com.safra.app` and version code `1`. The team SHA-1 appears in the checked-in Android OAuth configuration. The historical signer does not. A future APK signed only with the team key cannot update those installations in place. Inventory any APKs delivered outside the repository and compare the actual installed signer, including the Play app-signing certificate if applicable. Raise the version code for the next distribution. [Android update requirements](https://developer.android.com/google/play/app-updates) · [Android signing and key rotation](https://developer.android.com/studio/publish/app-signing)

If the team controls the old key, assess Android signing lineage and prove the update on each supported Android version and distribution channel before announcing compatibility. If that path is unavailable, retain the existing installation while users sync server-backed data and preserve any unsynced drafts. A separately published package can allow a side-by-side transition if the team supports it. Otherwise schedule a voluntary reinstall after users confirm their data is synchronized or exported. Verify Firebase OAuth configuration and FCM for whichever package and certificate users will install.

## Verification

| Check | Result |
| --- | --- |
| Backend unit suite in Conda `cms` with pytest 8.4.2 | 209 passed. Existing FCM message construction and FastAPI telemetry produced four deprecation warnings. |
| Alembic with isolated PostgreSQL | Upgrades passed on four databases starting empty, at `20261207_0006`, at the Google head and at the email registration head. Assertions covered the single head, auth tables, the nullable password column, and preservation of seeded password, identity and verification timestamp data. Offline downgrade generated SQL. |
| PostgreSQL concurrency and workflows | 16 passed. Both forced outcomes of the Google-versus-OTP race preserved one account and one session. Tests also exercised OTP single consumption, database rollback, concurrent expedition form edits, reservations and notifications. The live Cloudinary check skipped because the run used no Cloudinary credentials. Tests that require a live Neon connection were outside the run. |
| Full Flutter suite | 255 passed. Coverage includes Google signup for both roles, Back during exchange and linking, stale registration responses, implicit native sign-out, OTP, session refresh, SAFRA-20, offline cache and FCM account transitions. The lockfile resolved with `flutter pub get --offline --enforce-lockfile`. |
| Flutter static analysis | Zero errors or warnings. The SDK reported 116 informational deprecation diagnostics. |
| Staged diff | `git diff --cached --check` passed. All merge conflicts are resolved and staged. |

Automated verification used disposable loopback databases and mocked external services. The isolated PostgreSQL instance was stopped afterward. APK signature and package metadata came from `apksigner` and `aapt`.

## Physical-device checklist

1. Run the merged backend against a staging database upgraded to `20261219_0009`. Configure staging Brevo and a matching Firebase project for the app and backend. Enable Google sign-in and register the SHA-1 and SHA-256 of the exact debug signer with the Android package and OAuth client. Use test inboxes and an Android device with Google Play services. Check project, OAuth client and signer configuration if the chooser repeatedly reports cancellation after selecting an account. [Firebase Android setup](https://firebase.google.com/docs/auth/android/google-signin)
2. Run a debug build with `flutter run --debug --dart-define=SAFRA_API_URL=<staging HTTPS API base>/api/v1`. For a local backend use an isolated database and `adb reverse tcp:8003 tcp:8003`, then pass `http://127.0.0.1:8003/api/v1` as the API base. Use a debug installation or a separate device whose existing Safra installation can be preserved.
3. Register a Traveler and an Agency with fresh email/password accounts. Check real Brevo delivery, wrong and expired codes, resend and rejection of the superseded code. Verify the account stays signed out until OTP passes, then lands in the correct role. Repeat with a fresh Gmail Google identity for each role. Check that the Google flow opens the correct home after submitting its role form and skips Brevo.
4. Test Google linking to a verified password account with a wrong password and then the right password. Try an external-address Google identity and follow the OTP-then-link path. During picker, exchange, signup and linking, press Back and confirm Safra stays signed out. Retry with another Google account and confirm its session survives delayed cleanup.
5. Check cold start, offline restore and reconnect, online and offline logout, and refresh expiry returning to guest. Verify the Google avatar or fallback, deep-link role landing, Agency preparation and management, and FCM notifications after switching accounts. Repeat the authentication forms in English, French and Arabic with large text and an open keyboard.
6. After the signing path is approved for distribution, test an update on a device with a representative old APK and existing local data before publishing. Use the expected production signing channel and an incremented version code.

## Deployment prerequisites and limitations

- Back up the target database, rehearse the migration and check its single head before enabling the integrated clients. Coordinate the server and mobile rollout because older clients cannot complete the OTP contract. Verify the staging Firebase project, service-account permissions, Brevo sender and OTP secrets, account recovery procedures and the Android signing transition before release.
- Native Google account picker behavior, real Brevo delivery in the combined build, FCM delivery on hardware and the APK update path require the physical checks above. Web and desktop keep email authentication. The Android Google proof uses the configured Firebase project and its stable UID.
- If Back arrives after the server has committed a Google signup or link, the account or link can already exist. Flutter drops the response and attempts to revoke its refresh credential. Sign in again to recover a completed account. A response that never arrives leaves the client without the refresh credential to revoke. Existing access tokens expire under the Safra token lifetime, and Firebase revocation protects future exchanges.

## Physical-device verification

The combined authentication implementation was successfully
tested on a physical Android device against the isolated
PostgreSQL database.

Both Traveler and Agency registrations worked using:
- Email/password with real Brevo OTP verification.
- Google authentication through Firebase.

The Android Firebase debug certificate and local backend
Firebase credentials were configured for testing.

No production database was modified.
