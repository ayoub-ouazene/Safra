from datetime import datetime, timedelta, timezone

import pytest
from sqlalchemy import select

from app.db.models import AgencyProfile
from app.main import app
from test_reservations_api import agency_token, client, traveler_token


PAYLOAD = {
    'capacity': 40, 'travelers': 30, 'target_profit': '30000',
    'costs': [
        {'name': 'Bus', 'basis': 'fixed', 'unit_cost': '60000', 'quantity': 1},
        {'name': 'Meals', 'basis': 'per_traveler', 'unit_cost': '1000', 'quantity': 1},
    ],
}


def set_plan(tier, expiry=None, *, removed=False):
    with app.state.test_session_factory() as db:
        agency = db.scalar(select(AgencyProfile))
        agency.plan_tier = tier
        agency.plan_expires_at = expiry
        if removed:
            agency.removed_at = datetime.now(timezone.utc)
        db.commit()


def test_guest_and_traveler_cannot_use_calculator(client):
    assert client.get('/api/v1/agency/pricing/access').status_code == 401
    assert client.post('/api/v1/agency/pricing/estimate', json=PAYLOAD).status_code == 401
    headers = traveler_token(client)
    assert client.get('/api/v1/agency/pricing/access', headers=headers).status_code == 403
    assert client.post('/api/v1/agency/pricing/estimate', headers=headers, json=PAYLOAD).status_code == 403


@pytest.mark.parametrize('tier,expiry', [
    ('simple', None),
    ('simple', datetime.now(timezone.utc) + timedelta(days=20)),
    ('pro', datetime.now(timezone.utc) - timedelta(seconds=1)),
])
def test_simple_and_expired_plans_are_rejected_without_mutating_plan(client, tier, expiry):
    headers = agency_token(client)
    set_plan(tier, expiry)
    for method, path, kwargs in [
        ('get', '/api/v1/agency/pricing/access', {}),
        ('post', '/api/v1/agency/pricing/estimate', {'json': PAYLOAD}),
    ]:
        response = getattr(client, method)(path, headers=headers, **kwargs)
        assert response.status_code == 403, response.text
        assert response.json()['error']['code'] == 'PRO_REQUIRED'
    with app.state.test_session_factory() as db:
        assert db.scalar(select(AgencyProfile)).plan_tier == tier


@pytest.mark.parametrize('expiry', [None, datetime.now(timezone.utc) + timedelta(days=30)])
def test_active_pro_can_calculate_and_no_budget_is_persisted(client, expiry):
    headers = agency_token(client)
    set_plan('pro', expiry)
    before = client.get('/api/v1/agency/me', headers=headers).json()
    access = client.get('/api/v1/agency/pricing/access', headers=headers)
    assert access.status_code == 200, access.text
    assert 'server_now' in access.json()
    assert (access.json()['expires_at'] is None) == (expiry is None)
    result = client.post('/api/v1/agency/pricing/estimate', headers=headers, json=PAYLOAD)
    assert result.status_code == 200, result.text
    assert result.json()['suggested_price'] == '4000.00'
    assert result.json()['current']['profit'] == '30000.00'
    assert client.get('/api/v1/agency/me', headers=headers).json() == before
    assert client.get('/api/v1/agency/trips', headers=headers).json() == []


def test_entitlement_is_rechecked_for_every_estimate(client):
    headers = agency_token(client)
    set_plan('pro', datetime.now(timezone.utc) + timedelta(days=3))
    assert client.get('/api/v1/agency/pricing/access', headers=headers).status_code == 200
    set_plan('simple')
    assert client.post('/api/v1/agency/pricing/estimate', headers=headers, json=PAYLOAD).status_code == 403


def test_removed_agency_and_invalid_budgets_are_rejected(client):
    headers = agency_token(client)
    set_plan('pro')
    for changes in [{'travelers': 41}, {'costs': []}, {'revenue_fee_percent': '100'}, {'plan_tier': 'pro'}]:
        response = client.post('/api/v1/agency/pricing/estimate', headers=headers, json={**PAYLOAD, **changes})
        assert response.status_code == 422, response.text
    set_plan('pro', removed=True)
    assert client.get('/api/v1/agency/pricing/access', headers=headers).status_code == 404
    assert client.post('/api/v1/agency/pricing/estimate', headers=headers, json=PAYLOAD).status_code == 404
