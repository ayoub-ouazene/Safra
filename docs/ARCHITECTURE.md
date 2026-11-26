# Safra MVP Application Architecture

## 1. System boundary

```mermaid
flowchart LR
  Flutter[Flutter Android / iOS]
  Local[(Local SQLite / Drift)]
  Prefs[SharedPreferences]
  Secure[OS Secure Storage]
  API[FastAPI REST API]
  PG[(Neon PostgreSQL)]
  Files[(Cloudinary - signed FastAPI uploads)]
  FCM[Firebase Cloud Messaging]

  Flutter <--> Local
  Flutter <--> Prefs
  Flutter <--> Secure
  Flutter <-- HTTPS / JSON --> API
  API <--> PG
  API <--> Files
  API <--> Worker[Async FCM worker]\n  Worker --> FCM
  FCM --> Flutter
```

Flutter never connects directly to PostgreSQL/Neon. FastAPI owns authentication, authorization, business rules, data validation, transactions and file access decisions.

## 2. Mobile layers

Use a feature-first architecture with clear boundaries:

- **Presentation:** pages, widgets, view models/notifiers, form state. No raw SQL or direct HTTP calls.
- **Domain (when useful):** entities, repository interfaces, use cases for complex workflows. Avoid adding abstraction for every trivial getter.
- **Data:** DTOs, API data sources, local Drift DAOs, repository implementations, mappers.
- **Core:** app configuration, theme, router, localization, network, secure storage, local DB, error mapping and shared widgets.

A repository is the single source of truth for each feature. For read-only offline features, the repository can emit cached data first and refresh from API. For write operations in MVP, the API must succeed before the local cache is updated.

## 3. Backend layers

```text
HTTP Router -> Authentication/Authorization -> Pydantic Schema -> Service -> Repository -> SQLAlchemy -> PostgreSQL
                                                       |-> File storage adapter
                                                       |-> Notification dispatcher/FCM
```

- Routers handle HTTP concerns and delegate.
- Schemas validate request/response data.
- Services contain product rules and transaction boundaries.
- Repositories contain database queries.
- Models represent SQLAlchemy mappings.
- Integrations isolate Cloudinary and FCM. PostgreSQL notification rows are authoritative; the asynchronous FCM worker retries delivery, removes invalid tokens, and push failures never roll back committed in-app notification rows.

Use one transaction per business operation where required, especially reservation submission, approval, cancellation, and announcement publication.

## 4. Authentication and authorization

- Passwords are hashed with a modern password hashing scheme such as Argon2id (or a reviewed equivalent).
- Use short-lived access tokens and rotating/revocable refresh sessions.
- Store only hashed refresh tokens in PostgreSQL.
- Store refresh token on device in OS secure storage.
- Server loads the user's account type and status; do not trust the account type sent by Flutter.
- Agency endpoints check agency ownership, not merely the `agency_owner` role.
- Traveler endpoints enforce record-level ownership.

## 5. Reservation transaction

### Submission

1. Authenticate traveler.
2. Load published trip and current published form version.
3. Validate trip is open and form version belongs to trip.
4. Validate participant count, companion setting, required fields, options and files.
5. Create reservation, participant rows, answers, attachment links, initial history record and agency notification in a transaction.
6. Return reservation reference and pending status.

### Agency decision

1. Authenticate agency owner and verify trip ownership.
2. Begin transaction and lock trip row with `FOR UPDATE`.
3. Load request and validate current status.
4. For confirmation, sum seats in confirmed reservations and check capacity.
5. Update status/review metadata, insert history row and traveler notification atomically.
6. Commit; dispatch FCM asynchronously.

## 6. Offline read model

The local DB is a cache, not an authority. Only cache trip snapshots, the current user's reservation snapshots, and announcements authorized by API. Show `cached_at` and stale status. No offline mutation of bookings/capacity/agency review is allowed.

## 7. Database and deployment

- Neon PostgreSQL is reached using backend environment credentials. Cloudinary credentials are also backend-only; FastAPI signs uploads and the worker handles FCM delivery asynchronously.
- Use pooled connection URL for the running API where suitable; use a migration-compatible direct connection configuration for Alembic if needed.
- Alembic migrations are the only supported schema-change mechanism.
- Local dev/test database should also be PostgreSQL to catch dialect differences.
- Keep migrations reviewed and reversible where practical.

## 8. Non-goals in MVP

No payment provider integration, marketplace, subscriptions, QR ticketing, check-in, memories, route maps, AI generator, cost calculator, advanced analytics, sponsored campaigns, automated verification, sellers or international travel.
