import hashlib
from concurrent.futures import ThreadPoolExecutor
from threading import Barrier
from uuid import UUID, uuid4

from app.db.models_reservations import CheckinEvent, OfflineCheckinReceipt, Reservation
from sqlalchemy import select
from sqlalchemy.orm import Session
from test_reservation_uniqueness_postgres import API, created, decide, headers, submit

pytest_plugins = ("test_reservation_uniqueness_postgres",)


def test_concurrent_offline_retries_and_reservation_lock_contention(
    client, engine, booking, accounts
):
    _, (owner, traveler, _) = accounts
    reservation = UUID(created(submit(client, booking, traveler))["id"])
    assert decide(client, reservation, owner, "confirm") == "confirmed"
    passes = client.get(
        f"{API}/reservations/{reservation}/passes", headers=headers(traveler)
    )
    code = passes.json()["participants"][0]["code"]
    path = f"{API}/agency/trips/{booking.trip}/check-in"
    assert client.post(f"{path}/start", headers=headers(owner)).status_code == 200
    roster = client.get(f"{path}/offline-roster", headers=headers(owner)).json()
    snapshot = roster["snapshot"]
    operation_id = uuid4()
    operation = {
        "operation_id": str(operation_id),
        "pass_id": code.split(".")[1],
        "snapshot": snapshot,
        "proof": hashlib.sha256(f"{snapshot}:{code}".encode()).hexdigest(),
    }

    def sync():
        return client.post(
            f"{path}/offline-sync", headers=headers(owner), json=operation
        )

    with Session(engine) as session:
        session.scalar(
            select(Reservation).where(Reservation.id == reservation).with_for_update()
        )
        busy = sync()
        assert busy.status_code == 503, busy.text
        assert busy.json()["error"]["code"] == "CHECKIN_RETRY"
        assert session.get(OfflineCheckinReceipt, (booking.trip, operation_id)) is None

    # Both requests begin before either response arrives.
    barrier = Barrier(2)

    def retry():
        barrier.wait(timeout=10)
        response = sync()
        assert response.status_code == 200, response.text
        return response.json()["result"]

    with ThreadPoolExecutor(max_workers=2) as executor:
        futures = [executor.submit(retry), executor.submit(retry)]
        assert [future.result(timeout=15) for future in futures] == ["checked_in"] * 2

    with Session(engine) as session:
        events = session.scalars(
            select(CheckinEvent).where(
                CheckinEvent.trip_id == booking.trip,
                CheckinEvent.action == "checked_in",
            )
        ).all()
        assert len(events) == 1
        assert (
            session.get(OfflineCheckinReceipt, (booking.trip, operation_id)) is not None
        )
