from datetime import datetime, timedelta, timezone
from uuid import UUID, uuid4

import pytest

from app.core.config import get_settings
from app.db.models import AgencyProfile, User
from app.db.models_reports import AgencyReport, AgencyReportReview
from app.main import app
from test_reservations_api import agency_token, traveler_token
from test_reservations_api import client as client  # noqa: PLC0414


@pytest.fixture
def reporting(client, monkeypatch):
    key = 'report-inbox-private-test-key-long-enough'
    monkeypatch.setenv('ADMIN_DASHBOARD_API_KEY', key)
    get_settings.cache_clear()
    with app.state.test_session_factory() as db:
        AgencyReport.__table__.create(db.get_bind())
        AgencyReportReview.__table__.create(db.get_bind())
    agency = agency_token(client)
    traveler = traveler_token(client, email='reporter@example.com')
    agency_user_id = UUID(client.get('/api/v1/me', headers=agency).json()['user_id'])
    with app.state.test_session_factory() as db:
        profile = db.query(AgencyProfile).filter_by(owner_user_id=agency_user_id).one()
        profile.agency_name = 'Atlas Journeys'
        agency_id = str(profile.id)
        db.commit()
    return client, agency_id, traveler, agency, {'X-Safra-Admin-Key': key}


def payload(**changes):
    return {'category': 'safety', 'description': 'The departure point was unsafe and not as described.',
            'idempotency_key': str(uuid4()), **changes}


def submit(reporting, body=None):
    client, agency_id, traveler, _, _ = reporting
    response = client.post(f'/api/v1/agencies/{agency_id}/reports', headers=traveler, json=body or payload())
    assert response.status_code == 201, response.text
    return response.json()


def test_only_active_travelers_can_submit(reporting):
    client, agency_id, traveler, agency, _ = reporting
    path = f'/api/v1/agencies/{agency_id}/reports'
    assert client.post(path, json=payload()).status_code == 401
    assert client.post(path, headers=agency, json=payload()).status_code == 403
    receipt = submit(reporting)
    assert set(receipt) == {'id', 'status', 'created_at'}
    assert receipt['status'] == 'open'
    with app.state.test_session_factory() as db:
        reporter = db.query(User).filter_by(email='reporter@example.com').one()
        reporter.account_status = 'suspended'
        db.commit()
    assert client.post(path, headers=traveler, json=payload()).status_code == 403


def test_retries_are_idempotent_and_keys_cannot_change_content(reporting):
    client, agency_id, traveler, _, _ = reporting
    body = payload(description='  A detailed report with sufficient context for review.  ')
    first = submit(reporting, body)
    assert submit(reporting, body)['id'] == first['id']
    response = client.post(f'/api/v1/agencies/{agency_id}/reports', headers=traveler,
                           json={**body, 'description': 'This is a different report with the same key.'})
    assert response.status_code == 409
    with app.state.test_session_factory() as db:
        assert db.query(AgencyReport).count() == 1
        assert db.get(AgencyReport, UUID(first['id'])).description == body['description'].strip()


def test_submission_keys_and_reporter_identity_are_scoped_to_the_authenticated_user(reporting):
    client, agency_id, _, _, admin = reporting
    body = payload()
    first = submit(reporting, body)
    other_traveler = traveler_token(client, email='another-reporter@example.com')
    second = client.post(f'/api/v1/agencies/{agency_id}/reports', headers=other_traveler, json=body)
    assert second.status_code == 201, second.text
    assert second.json()['id'] != first['id']
    detail = client.get(f"/api/v1/admin/agency-reports/{second.json()['id']}", headers=admin).json()
    assert detail['reporter_email'] == 'another-reporter@example.com'


@pytest.mark.parametrize('changes', [
    {'description': '   '}, {'description': 'short'}, {'description': 'x' * 4001},
    {'category': 'invalid'}, {'reporter_user_id': str(uuid4())}, {'status': 'resolved'},
    {'idempotency_key': 'invalid'},
])
def test_report_input_is_validated(reporting, changes):
    client, agency_id, traveler, _, _ = reporting
    response = client.post(f'/api/v1/agencies/{agency_id}/reports', headers=traveler, json=payload(**changes))
    assert response.status_code == 422, response.text


def test_target_must_be_available(reporting):
    client, agency_id, traveler, _, _ = reporting
    assert client.post(f'/api/v1/agencies/{uuid4()}/reports', headers=traveler, json=payload()).status_code == 404
    with app.state.test_session_factory() as db:
        db.get(AgencyProfile, UUID(agency_id)).removed_at = datetime.now(timezone.utc)
        db.commit()
    assert client.post(f'/api/v1/agencies/{agency_id}/reports', headers=traveler, json=payload()).status_code == 404


def test_daily_limit_excludes_retries_and_expires(reporting):
    client, agency_id, traveler, _, _ = reporting
    first_payload = payload()
    first = submit(reporting, first_payload)
    for _ in range(9):
        submit(reporting)
    assert submit(reporting, first_payload)['id'] == first['id']
    limited = client.post(f'/api/v1/agencies/{agency_id}/reports', headers=traveler, json=payload())
    assert limited.status_code == 429
    assert limited.json()['error']['code'] == 'REPORT_LIMIT_REACHED'
    with app.state.test_session_factory() as db:
        db.get(AgencyReport, UUID(first['id'])).created_at = datetime.now(timezone.utc) - timedelta(days=2)
        db.commit()
    submit(reporting)


def test_inbox_detail_and_reviews_require_private_admin_access(reporting):
    client, _, traveler, agency, admin = reporting
    report = submit(reporting)
    path = f"/api/v1/admin/agency-reports/{report['id']}"
    review = {'status': 'reviewing', 'note': 'Investigating.', 'expected_version': 1, 'reviewer': 'admin@example.com'}
    for headers in ({}, traveler, agency, {'X-Safra-Admin-Key': 'wrong'}):
        assert client.get('/api/v1/admin/agency-reports', headers=headers).status_code == 401
        assert client.get(path, headers=headers).status_code == 401
        assert client.patch(path, headers=headers, json=review).status_code == 401
    detail = client.get(path, headers=admin)
    assert detail.status_code == 200, detail.text
    assert detail.json()['agency_name'] == 'Atlas Journeys'
    assert detail.json()['reporter_email'] == 'reporter@example.com'
    assert detail.json()['reporter_name'] == 'Test Traveler'
    assert detail.json()['reviews'] == []


def test_admin_review_history_and_conflicts_without_changing_agency(reporting):
    client, agency_id, _, _, admin = reporting
    report = submit(reporting)
    path = f"/api/v1/admin/agency-reports/{report['id']}"
    with app.state.test_session_factory() as db:
        before = db.get(AgencyProfile, UUID(agency_id)).verification_status
    body = {'status': 'reviewing', 'note': '  Checking with the traveler.  ', 'expected_version': 1, 'reviewer': 'admin@example.com'}
    response = client.patch(path, headers=admin, json=body)
    assert response.status_code == 200, response.text
    data = response.json()
    assert data['version'] == 2
    assert data['internal_note'] == 'Checking with the traveler.'
    assert len(data['reviews']) == 1
    assert data['reviews'][0]['previous_status'] == 'open'
    assert data['reviews'][0]['reviewer'] == 'admin@example.com'
    assert client.patch(path, headers=admin, json=body).status_code == 409
    unchanged = client.patch(path, headers=admin, json={**body, 'expected_version': 2})
    assert unchanged.status_code == 200, unchanged.text
    assert unchanged.json()['version'] == 2
    assert len(unchanged.json()['reviews']) == 1
    resolved = client.patch(path, headers=admin, json={**body, 'expected_version': 2, 'status': 'resolved', 'note': 'Resolved with the traveler.'})
    assert resolved.status_code == 200, resolved.text
    assert len(resolved.json()['reviews']) == 2
    with app.state.test_session_factory() as db:
        assert db.get(AgencyProfile, UUID(agency_id)).verification_status == before
    assert client.patch(path, headers=admin, json={**body, 'expected_version': 3, 'status': 'banned'}).status_code == 422
    assert client.get(f'/api/v1/admin/agency-reports/{uuid4()}', headers=admin).status_code == 404


def test_inbox_filters_counts_search_pagination_and_audit_retention(reporting):
    client, agency_id, _, _, admin = reporting
    reports = [submit(reporting) for _ in range(3)]
    client.patch(f"/api/v1/admin/agency-reports/{reports[0]['id']}", headers=admin,
                 json={'status': 'dismissed', 'note': 'Reviewed.', 'expected_version': 1, 'reviewer': 'admin@example.com'})
    listed = client.get('/api/v1/admin/agency-reports?limit=2', headers=admin)
    assert listed.status_code == 200, listed.text
    data = listed.json()
    assert data['total'] == 3 and data['has_more'] is True and len(data['items']) == 2
    assert data['counts'] == {'open': 2, 'dismissed': 1}
    assert all('internal_note' not in row for row in data['items'])
    second = client.get('/api/v1/admin/agency-reports?limit=2&offset=2', headers=admin).json()
    assert len(second['items']) == 1 and second['has_more'] is False
    assert not ({r['id'] for r in data['items']} & {r['id'] for r in second['items']})
    for q in ('Atlas', 'reporter@example.com', 'Test Traveler'):
        assert client.get('/api/v1/admin/agency-reports', params={'q': q}, headers=admin).json()['total'] == 3
    assert client.get('/api/v1/admin/agency-reports?q=nobody', headers=admin).json()['total'] == 0
    assert client.get('/api/v1/admin/agency-reports?status=dismissed', headers=admin).json()['total'] == 1
    with app.state.test_session_factory() as db:
        db.get(AgencyProfile, UUID(agency_id)).removed_at = datetime.now(timezone.utc)
        db.query(User).filter_by(email='reporter@example.com').one().deleted_at = datetime.now(timezone.utc)
        db.commit()
    assert client.get('/api/v1/admin/agency-reports', headers=admin).json()['total'] == 3
