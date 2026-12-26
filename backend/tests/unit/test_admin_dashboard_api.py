from datetime import UTC, datetime
from uuid import UUID, uuid4

from app.core.config import get_settings
from app.db.models import AgencyProfile, Notification
from app.db.models_agency_verification import AgencyVerificationDocument, AgencyVerificationSubmission
from app.main import app
from app.modules.reservations.passes import validate_pass_code
from test_reservations_api import agency_token, create_trip, publish_trip_with_form, reservation_payload, traveler_token
from test_reservations_api import client as client  # noqa: PLC0414


def test_dashboard_auth_statistics_and_review(client, monkeypatch):
    key = 'dashboard-test-key-with-enough-random-characters'
    monkeypatch.setenv('ADMIN_DASHBOARD_API_KEY', key)
    get_settings.cache_clear()
    agency = agency_token(client)
    traveler_token(client)
    agency_user_id = UUID(client.get('/api/v1/me', headers=agency).json()['user_id'])
    with app.state.test_session_factory() as db:
        AgencyVerificationSubmission.__table__.create(db.get_bind(), checkfirst=True)
        AgencyVerificationDocument.__table__.create(db.get_bind(), checkfirst=True)
        profile = db.query(AgencyProfile).filter_by(owner_user_id=agency_user_id).one()
        profile.verification_status = 'under_review'
        agency_id = profile.id
        db.add(AgencyVerificationSubmission(
            id=uuid4(), agency_id=agency_id, status='under_review', submitted_at=datetime.now(UTC),
        ))
        db.commit()

    assert client.get('/api/v1/admin/overview').status_code == 401
    assert client.get('/api/v1/admin/overview', headers={'X-Safra-Admin-Key': 'wrong'}).status_code == 401
    headers = {'X-Safra-Admin-Key': key}
    overview = client.get('/api/v1/admin/overview', headers=headers)
    assert overview.status_code == 200, overview.text
    assert overview.json()['pending_agencies'] == 1
    assert overview.json()['travelers'] == 1
    accounts = client.get('/api/v1/admin/accounts', headers=headers)
    assert accounts.status_code == 200, accounts.text
    assert len(accounts.json()) == 2
    travelers = client.get('/api/v1/admin/accounts?kind=traveler', headers=headers)
    assert travelers.status_code == 200, travelers.text
    assert [row['type'] for row in travelers.json()] == ['traveler']
    detail = client.get(f'/api/v1/admin/agencies/{agency_id}', headers=headers)
    assert detail.status_code == 200, detail.text
    assert detail.json()['submissions'][0]['status'] == 'under_review'
    submission_id = detail.json()['submissions'][0]['id']
    stale = client.post(f'/api/v1/admin/agencies/{agency_id}/review', headers=headers,
                        json={'submission_id': str(uuid4()), 'decision': 'verify'})
    assert stale.status_code == 409
    rejected = client.post(f'/api/v1/admin/agencies/{agency_id}/review', headers=headers,
                           json={'submission_id': submission_id, 'decision': 'reject', 'note': ''})
    assert rejected.status_code == 422
    approved = client.post(f'/api/v1/admin/agencies/{agency_id}/review', headers=headers,
                           json={'submission_id': submission_id, 'decision': 'verify', 'note': 'Documents checked'})
    assert approved.status_code == 200, approved.text
    assert approved.json()['status'] == 'verified'
    assert client.post(f'/api/v1/admin/agencies/{agency_id}/review', headers=headers,
                       json={'submission_id': submission_id, 'decision': 'verify'}).status_code == 409


def test_dashboard_moderation_keeps_records_and_revokes_access(client, monkeypatch):
    key = 'dashboard-test-key-with-enough-random-characters'
    monkeypatch.setenv('ADMIN_DASHBOARD_API_KEY', key)
    get_settings.cache_clear()
    admin = {'X-Safra-Admin-Key': key}
    traveler = traveler_token(client)
    agency = agency_token(client)
    traveler_id = client.get('/api/v1/me', headers=traveler).json()['user_id']
    agency_user_id = UUID(client.get('/api/v1/me', headers=agency).json()['user_id'])
    with app.state.test_session_factory() as db:
        agency_id = db.query(AgencyProfile).filter_by(owner_user_id=agency_user_id).one().id
    trip = create_trip(client, agency)
    assert trip.status_code == 201, trip.text
    trip_id = trip.json()['id']

    assert client.post(f'/api/v1/admin/accounts/{traveler_id}/moderate', json={'action': 'suspend'}).status_code == 401
    suspended = client.post(f'/api/v1/admin/accounts/{traveler_id}/moderate', headers=admin, json={'action': 'suspend'})
    assert suspended.status_code == 200, suspended.text
    assert suspended.json()['status'] == 'suspended'
    assert client.get('/api/v1/me', headers=traveler).status_code == 403
    activated = client.post(f'/api/v1/admin/accounts/{traveler_id}/moderate', headers=admin, json={'action': 'activate'})
    assert activated.status_code == 200, activated.text
    assert client.get('/api/v1/me', headers=traveler).status_code == 401

    removed_trip = client.post(f'/api/v1/admin/trips/{trip_id}/remove', headers=admin)
    assert removed_trip.status_code == 200, removed_trip.text
    agency_trips = client.get('/api/v1/agency/trips', headers=agency)
    assert agency_trips.status_code == 200, agency_trips.text
    assert all(row['id'] != trip_id for row in agency_trips.json())
    trips = client.get('/api/v1/admin/trips?status=removed', headers=admin)
    assert trips.status_code == 200, trips.text
    assert trips.json()[0]['id'] == trip_id
    assert trips.json()[0]['status'] == 'removed'

    removed_account = client.post(f'/api/v1/admin/accounts/{traveler_id}/moderate', headers=admin, json={'action': 'remove'})
    assert removed_account.status_code == 200, removed_account.text
    assert removed_account.json()['status'] == 'removed'
    assert client.post(f'/api/v1/admin/accounts/{traveler_id}/moderate', headers=admin, json={'action': 'activate'}).status_code == 409

    agency_removed = client.post(f'/api/v1/admin/agencies/{agency_id}/remove', headers=admin)
    assert agency_removed.status_code == 200, agency_removed.text
    assert client.get('/api/v1/me', headers=agency).status_code == 401
    with app.state.test_session_factory() as db:
        assert db.get(AgencyProfile, agency_id).removed_at is not None


def test_admin_removing_published_trip_invalidates_tickets_and_notifies_bookers(client, monkeypatch):
    key = 'dashboard-test-key-with-enough-random-characters'
    monkeypatch.setenv('ADMIN_DASHBOARD_API_KEY', key)
    get_settings.cache_clear()
    admin = {'X-Safra-Admin-Key': key}
    agency = agency_token(client)
    traveler = traveler_token(client)
    trip_id, form = publish_trip_with_form(client, agency)
    listed = client.get('/api/v1/admin/trips', headers=admin)
    assert listed.status_code == 200, listed.text
    assert next(row for row in listed.json() if row['id'] == trip_id)['publicly_available'] is True
    submitted = client.post(f'/api/v1/trips/{trip_id}/reservations', headers=traveler,
                            json=reservation_payload(form))
    assert submitted.status_code == 201, submitted.text
    reservation_id = submitted.json()['id']
    confirmed = client.post(f'/api/v1/agency/reservations/{reservation_id}/decision', headers=agency,
                            json={'decision': 'confirm'})
    assert confirmed.status_code == 200, confirmed.text
    ticket_path = f'/api/v1/reservations/{reservation_id}/passes'
    code = client.get(ticket_path, headers=traveler).json()['participants'][0]['code']
    assert code

    removed = client.post(f'/api/v1/admin/trips/{trip_id}/remove', headers=admin)
    assert removed.status_code == 200, removed.text
    listed_after = client.get('/api/v1/admin/trips', headers=admin)
    assert next(row for row in listed_after.json() if row['id'] == trip_id)['publicly_available'] is False
    assert client.get(f'/api/v1/trips/{trip_id}').status_code == 404
    assert client.get(ticket_path, headers=traveler).json()['state'] == 'inactive'
    with app.state.test_session_factory() as db:
        assert validate_pass_code(db, code) is None
        assert db.query(Notification).filter_by(related_reservation_id=UUID(reservation_id), notification_type='trip_cancelled').count() == 1
