<p align="center">
  <a href="https://safra-travel-dz.vercel.app/"><img src="mobile/assets/branding/safra_full_logo.svg" width="144" alt="Safra · سفرة"></a>
</p>

<h1 align="center">Safra · سفرة</h1>

<p align="center">
  <strong>Discover and organize group trips across Algeria.</strong><br>
  Browse upcoming trips, reserve places for your group, and check in with a personal QR ticket.
</p>

<p align="center">
  <a href="https://safra-travel-dz.vercel.app/trips">Explore trips</a> ·
  <a href="https://github.com/ayoub-ouazene/Safra/releases">Android downloads</a> ·
  <a href="https://safra-travel-dz.vercel.app/guide">How Safra works</a>
</p>

| Live site | URL |
| --- | --- |
| Safra Travel DZ | <https://safra-travel-dz.vercel.app/> |
| Safra Control · Staff sign-in required | <https://safra-dashboard.vercel.app/> |

Safra connects travelers with Algerian travel agencies. A traveler can open a shared trip in a browser, join through the mobile app, and return after the trip for photos and reviews. Agencies use the same app to publish itineraries, manage reservations, and check people in at departure. Safra staff review agencies and handle reports in a separate private dashboard.

The mobile app and public website support **English, French, and Arabic**, including right-to-left layouts. Trip titles and descriptions appear in the language the agency used.

[Features](#features) · [Architecture](#architecture) · [Local setup](#local-setup) · [Integrations](#integrations) · [Testing](#testing) · [Releases](#releases) · [Documentation](#documentation)

## Features

| Stage | Travelers | Agencies |
| --- | --- | --- |
| Discover | Browse as a guest, search by destination, compare prices, and view public agency profiles and reviews. | Add a logo and social links, submit verification documents, and publish trips with cover photos and map pins. |
| Register | Sign in with email or Google, fill out the trip form, and add companions when allowed. | Build registration forms, review submitted answers and attachments, and manage requests, capacity, and waiting lists. |
| Prepare | Track a request, save or share individual QR tickets, add a confirmed trip to Google Calendar, or request cancellation. | Send announcements, contact participants by phone or WhatsApp, and open check-in when ready. |
| Travel | Present a ticket for each person and see their check-in status. | Scan tickets online, see who is present or missing, and undo a mistaken check-in. |
| Return | Revisit past trips, view shared photos, rate the agency, or report a problem privately. | Share a Google Drive album with participants and reuse a past trip as a template for a new departure. |

<p align="center">
  <img src="web/public/assets/traveler-explore.png" width="29%" alt="Explore trips by departure and destination">
  &nbsp;
  <img src="web/public/assets/traveler-reserve.png" width="29%" alt="Complete a trip registration form">
  &nbsp;
  <img src="web/public/assets/traveler-follow.png" width="29%" alt="Track confirmed, pending and waitlisted reservations">
  <br>
  <sub>Traveler screens with sample data · Explore trips, register, and track bookings</sub>
</p>

<details>
<summary><strong>View agency screens</strong></summary>

<p align="center">
  <img src="web/public/assets/agency-publish.png" width="29%" alt="Manage an expedition">
  &nbsp;
  <img src="web/public/assets/agency-forms.png" width="29%" alt="Choose registration questions">
  &nbsp;
  <img src="web/public/assets/agency-review.png" width="29%" alt="Review incoming booking requests">
</p>

</details>

### How a booking works

If one traveler books for three people, the agency reviews **one request for three places**. Confirmation produces **three individual QR tickets**. The traveler can share each companion’s ticket separately. Scanning one ticket marks only that person present. The tickets identify participants without assigning numbered seats. A cancellation request suspends the tickets. Cancellation or trip completion invalidates them.

- **Capacity** — FastAPI checks available places when the agency confirms a request. A pending request or waiting-list position does not guarantee a place.
- **Forms** — Each booking keeps the form version used at submission. Agencies see submitted details and the traveler’s profile photo. Changing the form later preserves earlier answers.
- **Offline access** — Travelers can read supported cached trip details, bookings, and announcements. Booking changes, check-in, and live location require a connection.
- **Notifications** — The in-app inbox keeps updates even if push delivery fails. Travelers and agencies can manage push notifications and contextual reminders in their profiles.

Agency owners scan their ID on the device during registration. Staff review business documents separately. Unverified agencies can publish trips, and travelers can check verification status on the agency’s profile.

### Agency plans

**Simple** covers publishing, reservations, check-in, announcements, and trip memories. An active **Pro** plan also gives agencies two tools.

- **Trip pricing calculator** — Compare fixed costs, costs per traveler, expected attendance, and target profit before setting a price.
- **Live trip map** — An agency can offer an optional location checkbox on the registration form. A checked-in primary traveler who opted in can start sharing from their Android ticket during the trip. The agency sees the latest position. Companions are never tracked through the booker’s phone.

Sharing can continue with the screen locked or Safra removed from Recents. The traveler can stop from the ticket or the Android notification. Positions older than 90 seconds disappear from the map. The server keeps only the latest fix per participant and expires inactive sessions after five minutes at most. Access ends when the trip or Pro period ends.

**Billing is in Chargily Pay test mode.** A verified checkout grants or extends Pro by one month or one year. The backend controls expiry. This flow covers agency subscriptions only. Safra does not collect traveler fares at checkout.

### Safra Control

The [private dashboard](https://safra-dashboard.vercel.app/) lets staff review verification documents, approve or reject submissions, investigate traveler reports, moderate accounts and trips, and monitor growth. Staff can also configure reminder rules and preview messages. Administrative removals hide records from the app while retaining them for audit.

## Architecture

| Component | Stack | Responsibility |
| --- | --- | --- |
| [Mobile](mobile/) | Flutter, Dart, Riverpod, GoRouter, Dio, Drift | Traveler and agency journeys, account-scoped SQLite cache, native Android services |
| [Public website](web/) | Next.js, React | Trip catalog, share previews, Android App Links, downloads, help, and account recovery |
| [Staff dashboard](dashboard/) | Next.js, React, bcrypt, JOSE | Administrator login, server-side requests to the admin API, and moderation |
| [Backend](backend/) | FastAPI, Pydantic, SQLAlchemy, Psycopg | Authentication, authorization, booking rules, integrations, and background jobs |
| [Database migrations](backend/alembic/) | PostgreSQL, Neon, Alembic | Schema changes and durable application records |

The three clients use the [versioned API](backend/app/api/v1/router.py). Only the backend connects to PostgreSQL. Cloudinary holds uploaded media and documents. Trip memories stay in Google Drive. The backend stores the folder link and optional note.

## Local setup

The commands below use **PowerShell**. Start each component in its own terminal from the repository root. Install only the tools needed for the components you plan to run.

| Component | Requirements | Local address |
| --- | --- | --- |
| API | Python 3.13+, an isolated PostgreSQL database or Neon development branch | [API docs](http://127.0.0.1:8000/docs) |
| Public website | Node.js 20.9+ and npm | [localhost:3000](http://localhost:3000) |
| Staff dashboard | Node.js 20.9+, npm, and the API | [localhost:3001](http://localhost:3001) |
| Android app | Flutter with Dart `^3.13.2`, Android SDK, JDK 17, and ADB | Android phone or emulator |

> [!IMPORTANT]
> The website and mobile app default to the hosted API. Use the local overrides below when testing changes. Keep development data separate from production.

### 1. Start the API

```powershell
Set-Location backend
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -e ".[test]"
if (!(Test-Path .env)) { Copy-Item .env.example .env }
```

Edit `backend/.env` before running migrations. Point both URLs at the **same development database**. For Neon, use the pooled host for application traffic and the direct host for migrations. The installed driver is Psycopg 3, so replace the `postgresql+psycopg2` prefix in the [example](backend/.env.example) with `postgresql+psycopg`.

```dotenv
ENVIRONMENT=development
DATABASE_URL=postgresql+psycopg://USER:PASSWORD@APP_HOST/DATABASE?sslmode=require
MIGRATION_DATABASE_URL=postgresql+psycopg://USER:PASSWORD@DIRECT_HOST/DATABASE?sslmode=require
SECRET_KEY=REPLACE_WITH_A_RANDOM_VALUE
```

Generate a fresh `SECRET_KEY` with `python -c "import secrets; print(secrets.token_urlsafe(48))"`. For local PostgreSQL, use the SSL settings appropriate for your server.

```powershell
.\.venv\Scripts\python.exe -m alembic upgrade head
.\.venv\Scripts\python.exe -m uvicorn app.main:app --reload --host 127.0.0.1 --port 8000
```

Open [health](http://127.0.0.1:8000/api/v1/health) to check the process, then [trips](http://127.0.0.1:8000/api/v1/trips?limit=1) to exercise a database read. An empty catalog is expected on a fresh database. Use [Swagger UI](http://127.0.0.1:8000/docs) to explore requests and responses.

### 2. Run the Android app

For a physical phone, enable USB debugging, connect the cable, and accept the authorization prompt.

```powershell
Set-Location mobile
flutter pub get
adb devices
adb reverse tcp:8000 tcp:8000
flutter run --debug --dart-define=SAFRA_API_URL=http://127.0.0.1:8000/api/v1
```

For the Android emulator, run this from `mobile/` instead of using USB forwarding.

```powershell
flutter run --debug --dart-define=SAFRA_API_URL=http://10.0.2.2:8000/api/v1
```

Restart Flutter after changing a Dart define. If the phone loses access after reconnecting, check `adb reverse --list` and repeat the forwarding command. A debug install can conflict with a signed APK because both use `com.safra.app`. Use a separate test device or emulator if you need to preserve the installed app’s data.

### 3. Run the public website

```powershell
Set-Location web
npm ci
$env:SAFRA_PUBLIC_API_URL = "http://127.0.0.1:8000/api/v1"
npm run dev
```

Open [the catalog](http://localhost:3000/trips) or [the guide](http://localhost:3000/guide). To preview the website alone with public hosted listings, omit the API override in a fresh terminal.

### 4. Run the private dashboard

Create `backend/.env` first. On the first run, the [setup script](dashboard/scripts/setup-local.ps1) prompts for an administrator email and a password of at least 16 characters. It writes a bcrypt hash and session secret to `dashboard/.env.local` and sets a matching `ADMIN_DASHBOARD_API_KEY` in the backend environment.

```powershell
Set-Location dashboard
npm ci
if (!(Test-Path .env.local)) { powershell -ExecutionPolicy Bypass -File scripts/setup-local.ps1 }
npm run dev
```

Restart FastAPI after the first setup, then sign in at [Safra Control](http://localhost:3001). The dashboard uses separate credentials from traveler and agency accounts. See the [dashboard guide](dashboard/README.md) for manual setup and deployment.

## Integrations

The API can start and serve the public catalog with the database and application secret alone. Configure the services below in `backend/.env` as needed. See the [backend environment template](backend/.env.example) for the full list of settings.

| Feature | Configuration |
| --- | --- |
| Email registration and recovery | Configure `BREVO_API_KEY`, a verified `BREVO_SENDER_EMAIL`, `BREVO_SENDER_NAME`, and a separate `EMAIL_OTP_SECRET`. Set `PASSWORD_RESET_WEBSITE_ORIGIN` to the trusted HTTPS website origin for reset links. |
| Google sign-in and push | Set `FIREBASE_SERVICE_ACCOUNT_JSON` to the complete Firebase Admin service account JSON. The Android `google-services.json` is client configuration. Register the signing certificate for each build that needs Google sign-in. |
| Images and documents | Set `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY`, and `CLOUDINARY_API_SECRET` for profile photos, trip covers, and authorized uploads. |
| Trip memories | Configure `GOOGLE_DRIVE_API_KEY` for public folder checks and the in-app gallery. Restricted folders may require permission in Drive. |
| Agency Pro | Use a Chargily **test** secret in `CHARGILY_SECRET_KEY`. Set `CHARGILY_PRO_MONTHLY_AMOUNT_DZD` and `CHARGILY_PRO_YEARLY_AMOUNT_DZD`. Configure `CHARGILY_RETURN_ORIGIN` and the webhook at `/api/v1/billing/chargily/webhook`. |
| Scheduled work | Set `CRON_SECRET` for the [daily Vercel job](backend/vercel.json). It handles pending push delivery, scheduled reminders, plan expiry, and expired location records. |

Keep backend credentials, admin secrets, signing keys, and local environment files out of Git. Never put server secrets in Flutter Dart defines or public browser variables.

## Testing

Run each command from the indicated directory after installing its dependencies.

| Directory | Check | Command |
| --- | --- | --- |
| `backend/` | Unit tests | `.\.venv\Scripts\python.exe -m pytest tests/unit -q` |
| `backend/` | Integration tests on disposable resources | `.\.venv\Scripts\python.exe -m pytest tests/integration -q` |
| `mobile/` | Static analysis and tests | `flutter analyze` then `flutter test` |
| `web/` | Website tests and production build | `npm test` then `npm run build` |
| `dashboard/` | Dashboard production build | `npm run build` |

Some integration tests read database and provider credentials from the shell. Check the [integration fixtures](backend/tests/integration/) before running them. Use an isolated database and test credentials.

### Test a complete trip

1. Sign in as an agency, create a trip with two places, add a cover, enable companions, publish the form, and publish the trip.
2. Open the trip as a guest. Sign in as a traveler and request both places in one booking.
3. Confirm the request as the agency. Check that the traveler receives two tickets and that both places count toward capacity.
4. Start check-in and scan one ticket. Verify that the other participant is still absent. Scan the same ticket again to check duplicate handling.
5. After the trip ends, share a Drive folder and check the traveler’s history, memories, and review options.

<details>
<summary><strong>Test live location with one Android phone</strong></summary>

The demo uses a temporary in-memory database and a simulated active trip. It can use real phone coordinates. The browser serves as the agency viewer.

In one terminal from the repository root, start the demo server.

```powershell
Set-Location backend
.\.venv\Scripts\python.exe -m scripts.location_demo
```

In a second terminal, start the debug-only Flutter entry point.

```powershell
Set-Location mobile
adb reverse tcp:8006 tcp:8006
flutter run --debug -t tool/location_demo.dart
```

Open [the local agency viewer](http://127.0.0.1:8006/) on the computer. Use the printed pairing code on both devices. Start sharing, check that the position updates, then stop from the notification and confirm the pin disappears. Stop the demo server when finished. Use `lib/main.dart` for the regular app.

</details>

## Releases

- **Database** — Review [Alembic revisions](backend/alembic/versions/) and run `alembic upgrade head` against the intended database before rolling out code that needs new tables. The [original SQL snapshot](database/schema_mvp.sql) documents the early MVP.
- **Backend and web** — Deploy `backend/`, `web/`, and `dashboard/` as separate Vercel projects. Set each project’s environment variables independently. The dashboard and backend must share the same admin API key.
- **Android** — Use the [signing template](mobile/android/key.properties.example) and [Shorebird build script](mobile/tool/build-shorebird-android.ps1). Review the release name and per-ABI build numbers before each new build. Native service, permission, or plugin changes require a new APK.
- **Distribution** — Publish signed APKs to [GitHub Releases](https://github.com/ayoub-ouazene/Safra/releases). Update the [website download manifest](web/lib/android-apks.js) and its tests. Check that the signing certificate matches the [Android App Links association](web/public/.well-known/assetlinks.json).

## Documentation

| Topic | References |
| --- | --- |
| Backend and database | [Backend guide](backend/BACKEND_GUIDE.md) · [Neon setup](docs/NEON_SETUP.md) · [API routes](backend/app/api/v1/router.py) |
| Mobile | [Flutter guide](mobile/documents/FLUTTER_GUIDE.md) · [Design system](mobile/documents/DESIGN_SYSTEM.md) · [Offline behavior](docs/OFFLINE_SYNC.md) |
| Trip features | [Templates and reviews](docs/trip-templates-reviews-map-improvements-report.md) · [Memories](docs/TRIP_MEMORIES.md) · [Pricing calculator](docs/TRIP_PRICING_CALCULATOR.md) · [Reminders](docs/REMINDERS.md) |
| Operations | [Website](web/README.md) · [Dashboard](dashboard/README.md) · [Android release notes](docs/android-ota-build-6-review.md) · [Security testing](docs/SECURITY_TESTING.md) |
| Project background | [Original MVP scope](docs/SAFRA_MASTER_CONTEXT.md) · [Architecture](docs/ARCHITECTURE.md) · [Final report](Safra%20Final%20Report.pdf) |

For help, privacy questions, or account requests, see the [Safra guide](https://safra-travel-dz.vercel.app/guide) or email [safra.contactme@gmail.com](mailto:safra.contactme@gmail.com).
