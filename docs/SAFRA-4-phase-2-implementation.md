# SAFRA-4 · Phase 2 implementation

The backend now enforces one active reservation per authenticated traveler and trip. PostgreSQL enforces the same rule for inserts and updates, including writes outside FastAPI. Same-key retries return the original reservation. A fresh request with an existing active reservation receives HTTP 409 with the existing reservation ID and status. [GitHub issue #31](https://github.com/ayoub-ouazene/Safra/issues/31) · [Phase 1 investigation](SAFRA-4-phase-1-investigation.md)

## Changes and decisions

| Files | Change |
| --- | --- |
| [Reservation service](../backend/app/modules/reservations/service.py#L41) | Checks idempotency before and after the existing trip row lock, checks for an active reservation, and resolves expected PostgreSQL conflicts after rollback. |
| [SQLAlchemy model](../backend/app/db/models_reservations.py) and [schema reference](../database/schema_mvp.sql) | Add the PostgreSQL partial unique index. The service keeps active statuses separate from occupied-seat statuses. |
| [Alembic revision](../backend/alembic/versions/20261220_0011_active_reservation_uniqueness.py) and [read-only duplicate audit](../database/audit_active_reservation_duplicates.sql) | Add transactional enforcement with an actionable preflight and an index-only downgrade. The audit reports IDs, statuses, seat counts and submission times for each duplicate group. |
| [API contract](API_CONTRACT.md#L61), [database architecture](DATABASE_ARCHITECTURE_MVP.md) and [schema checklist](../database/SCHEMA_REVIEW.md) | Document key compatibility, conflict precedence, rebooking and the database invariant. |
| [PostgreSQL regression tests](../backend/tests/integration/test_reservation_uniqueness_postgres.py) and [form-version regression](../backend/tests/unit/test_reservations_api.py) | Cover the API, database conflicts, concurrency and migration. The existing form-version test rejects its prior booking before exercising stale-form errors and protected uploads. |

The active set is `pending_review`, `confirmed`, `waitlisted` and `cancellation_requested`. Confirmed groups and cancellation requests continue to occupy seats. The terminal statuses `rejected`, `cancelled_by_traveler` and `cancelled_by_agency` leave the traveler eligible to rebook subject to the normal requirements. The unit of enforcement is the booker and trip. A reservation can still include multiple participants.

The service keeps the existing trip lock and writes the reservation, participants, answers, history, agency inbox notification and eligible push outbox rows in one transaction. It handles PostgreSQL unique violations from `uq_reservations_active_trip_booker` and the existing `uq_reservation_idempotency` only. After rollback, the service checks the committed rows for a replay or an active conflict. Other integrity failures follow the existing handling, with a generic HTTP 500 response and database details kept server-side. [Reservation service](../backend/app/modules/reservations/service.py#L41) · [Notification enqueue](../backend/app/modules/notifications/enqueue.py#L11)

## API behavior and conflict precedence

Once authentication and request schema validation pass, `POST /api/v1/trips/{trip_id}/reservations` applies these rules in order.

1. **Idempotency.** A key used by this traveler for this trip returns HTTP 201 and the original reservation in its current state, including terminal states. The same key on a different trip returns HTTP 409 `IDEMPOTENCY_KEY_CONFLICT` with empty details. The service checks again after taking the trip lock so a concurrent request can replay a reservation that just committed.
2. **Trip eligibility.** A new booking requires an existing, published trip. The existing trip errors take precedence over the active-reservation check.
3. **Active reservation.** A new booking with an existing active row returns HTTP 409 `ACTIVE_RESERVATION_EXISTS`, with `error.details.reservation_id` and `error.details.status`. During a rollout with historical duplicates, the service selects the most recently created active row, using the reservation ID as a tiebreaker. Omitted keys remain valid and are subject to the same active-reservation check.
4. **Booking eligibility and creation.** The service validates the current form, companion rules, headcount, available seats, answers and files. A successful new booking returns HTTP 201. An eligible traveler with a terminal reservation can submit a new booking with a fresh key.

If a conflicting row changes again before recovery can resolve it, the client can receive HTTP 409 `RESERVATION_STATE_CONFLICT` and retry. [API contract](API_CONTRACT.md#L61)

## Alembic revision and generated SQL

`20261220_0011` follows the previous head, `20261219_0010`. The migration takes a `SHARE` lock before checking for duplicates and holds it through index creation and commit. Reservation writers cannot enter between the check and index build. The preflight reports group and row counts with the path to the audit script. Failure rolls back the migration and leaves the Alembic revision and reservation data as they were. [PostgreSQL table locking](https://www.postgresql.org/docs/17/sql-lock.html) · [PostgreSQL index creation](https://www.postgresql.org/docs/17/sql-createindex.html)

Generated with `alembic upgrade 20261219_0010:20261220_0011 --sql`, with whitespace normalized and the Alembic heading comment omitted.

~~~sql
BEGIN;

LOCK TABLE public.reservations IN SHARE MODE;

DO $safra$
DECLARE
    duplicate_groups bigint;
    duplicate_reservations bigint;
BEGIN
    SELECT count(*), coalesce(sum(active_count), 0)
    INTO duplicate_groups, duplicate_reservations
    FROM (
        SELECT count(*) AS active_count
        FROM public.reservations
        WHERE status IN ('pending_review', 'confirmed', 'waitlisted', 'cancellation_requested')
        GROUP BY trip_id, booker_user_id
        HAVING count(*) > 1
    ) AS duplicates;

    IF duplicate_groups > 0 THEN
        RAISE EXCEPTION USING
            ERRCODE = '23505',
            MESSAGE = 'Cannot enforce active reservation uniqueness',
            DETAIL = format('%s duplicate active groups contain %s reservations.',
                            duplicate_groups, duplicate_reservations),
            HINT = 'Run database/audit_active_reservation_duplicates.sql and resolve the reported groups before retrying.';
    END IF;
END $safra$;

CREATE UNIQUE INDEX uq_reservations_active_trip_booker
    ON public.reservations (trip_id, booker_user_id)
    WHERE status IN ('pending_review', 'confirmed', 'waitlisted', 'cancellation_requested');

UPDATE alembic_version SET version_num='20261220_0011'
    WHERE alembic_version.version_num = '20261219_0010';

COMMIT;
~~~

Generated with `alembic downgrade 20261220_0011:20261219_0010 --sql`, with the Alembic heading comment omitted.

~~~sql
BEGIN;

DROP INDEX public.uq_reservations_active_trip_booker;

UPDATE alembic_version SET version_num='20261219_0010'
    WHERE alembic_version.version_num = '20261220_0011';

COMMIT;
~~~

## Before and after

| Scenario | Phase 1 | Phase 2 |
| --- | --- | --- |
| Double-tap from one review page | One submission call | One call. Same-page retries still reuse the key and new review pages generate a fresh one. |
| Sequential replay of the same key | Two 201 responses with the same ID | Two 201 responses with the same ID and current status, including after a terminal transition. |
| Concurrent same-key submissions | 201 + 500, one row | 201 + 201, same ID, one reservation and one set of submission records. |
| Sequential or concurrent submissions with distinct or omitted keys | Both rows could be inserted. Omitted keys reproduced sequentially. | One 201 and one 409 `ACTIVE_RESERVATION_EXISTS`, including concurrent omitted-key requests. |
| Fresh booking with any active status | A second active row was possible when capacity permitted. | 409 `ACTIVE_RESERVATION_EXISTS` with the original ID and exact active status. |
| Same traveler reuses a key across trips | 500 | 409 `IDEMPOTENCY_KEY_CONFLICT`, also when the second request loses a concurrent insert on a different trip. |
| Rejection and completed cancellations | Rebooking allowed when eligible. | Rebooking allowed when eligible. Verified rejection, pending and waitlisted withdrawal, and agency approval of a confirmed traveler's cancellation. A synthetic `cancelled_by_agency` row also permits rebooking on a published trip. |
| Two travelers or one booking with companions | Both supported. | Both supported. The group test verified two seats, one primary and one companion. |
| Direct insert or promotion of a terminal row into an active duplicate | The schema allowed duplicate pairs with distinct keys. | PostgreSQL rejected both through `uq_reservations_active_trip_booker`. |

The concurrency tests verified distinct PostgreSQL backend process IDs and synchronized the requests at database statements. The winning booking had one set of participants, answers, initial history, inbox notification and queued delivery for a synthetic device. Cancellation approval was tested with each request acquiring the lock first. The duplicate-bearing migration fixture used a cancelled trip with active reservation rows and verified that failure left those rows and the previous revision intact. After a test-only fixture update, the upgrade succeeded.

## Verification

| Check | Result |
| --- | --- |
| Full backend suite in Conda `cms`, Python 3.14.10 and disposable PostgreSQL 17.12 | 345 passed, 1 skipped. Enabled the local form-edit and submission race with `SAFRA_LOCAL_FORM_TEST=1`. The live Cloudinary test skipped because provider credentials were disabled. |
| SAFRA-4 PostgreSQL tests | 23 passed, included in the full backend suite. Covered all active and terminal statuses, same/different/missing-key races, cross-trip conflicts, winner recovery after rollback, unrelated integrity errors, direct inserts and updates, and migration upgrade, downgrade and duplicate failure. |
| Flutter review widget verification | 2 passed using the existing review test and the Phase 1 test double. The app code was unchanged. |
| Offline SQL | Executed the generated upgrade and downgrade SQL on a separate local database. Verified the revision and indexes in both directions. The SQLAlchemy index compiled to the same definition. |
| Static checks | Ruff passed for the new test file, migration and updated model. The service's four existing UTC-alias lint findings match the baseline. Both new Python files passed the format check. |

Tests ran with synthetic data and local databases. Email and push delivery used test doubles or disabled providers. The full suite reported seven deprecation warnings from Alembic configuration and the Firebase SDK.

## Production rollout and remaining risks

1. **Roll out the service guard to every booking API instance before applying the index.** Verify compatible 201 and 409 responses and drain older workers. Leave the guard in place throughout reconciliation. Pause any direct reservation writers that bypass the guard and keep them paused until the index is valid.
2. **Run the read-only audit on the authorized database.** If there are duplicates, agree on a resolution for each group with the responsible agency or operator. Inspect confirmed groups, pending cancellation approvals, waitlist order and cancelled trips with active reservation rows. Resolve the groups through approved operations that preserve reservation IDs, linked data, history and seat accounting. This migration has no reconciliation step. [Duplicate audit](../database/audit_active_reservation_duplicates.sql)
3. **Apply the revision in a controlled write window.** Repeat the audit and check for long-running transactions before running `alembic upgrade 20261220_0011` with the authorized migration connection at Read Committed isolation. The transaction waits for earlier writers, holds the table lock for the preflight and regular index build, then releases it at commit. The table scan and index build block reservation writes, so measure their runtime in staging and schedule accordingly. A remaining duplicate aborts the transaction and provides the audit path. [PostgreSQL table locking](https://www.postgresql.org/docs/17/sql-lock.html) · [PostgreSQL index creation](https://www.postgresql.org/docs/17/sql-createindex.html)
4. **Verify and resume.** Confirm the Alembic revision, `pg_index.indisvalid`, index columns and predicate. Verify the read-only audit is empty, exercise the replay and conflict paths and monitor lock waits, 409s and server errors. If a downgrade is required, retain the service guard and again restrict bypass writers before removing the index. Keep the reconciliation records.
5. **Record the open rollout questions.** Historical duplicate counts and production lock duration remain unknown. Existing Flutter clients still use their current error presentation. Production reconciliation, deployment and Flutter changes remain outside this phase.

Implementation and verification are complete on `fix/s2-duplicate-reservations`. Production Neon and Vercel were untouched. The work remains uncommitted and unpushed pending review.
