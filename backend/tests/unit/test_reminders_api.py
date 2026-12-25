from dataclasses import asdict
from datetime import datetime, timedelta, timezone
from uuid import UUID, uuid4

import pytest
from sqlalchemy import select
from app.core.config import get_settings
from app.db.models import AgencyProfile, Notification, User
from app.db.models_notifications import PushDevice, PushDelivery
from app.db.models_reminders import ReminderCampaign, ReminderCampaignAudit, ReminderDelivery, ReminderEvent, ReminderPreference
from app.db.models_reservations import Reservation, TripCheckinSession, TripFormField, TripFormVersion
from app.db.models_trips import Trip, TripMemories
from app.main import app
from app.modules.reminders.catalog import RULES
from app.modules.reminders import service
from test_reservations_api import agency_token, traveler_token, create_trip, publish_trip_with_form, reservation_payload
from test_reservations_api import client as client  # noqa: PLC0414


@pytest.fixture
def reminders(client, monkeypatch):
    monkeypatch.setenv('ADMIN_DASHBOARD_API_KEY', 'reminders-private-test-key-long-enough')
    get_settings.cache_clear()
    with app.state.test_session_factory() as db:
        for model in (ReminderCampaign, ReminderPreference, ReminderDelivery, ReminderEvent, ReminderCampaignAudit):
            model.__table__.create(db.get_bind())
        for key, rule in RULES.items():
            values = asdict(rule)
            values.pop('role')
            values.pop('group')
            db.add(ReminderCampaign(id=key, **values))
        db.commit()
    return client, {'X-Safra-Admin-Key': 'reminders-private-test-key-long-enough'}


def user_id(client, headers):
    return UUID(client.get('/api/v1/me', headers=headers).json()['user_id'])


def only_campaign(key):
    with app.state.test_session_factory() as db:
        for row in db.scalars(select(ReminderCampaign)):
            row.enabled = row.id == key
        db.commit()


def upcoming_trip(client, agency, **changes):
    response = create_trip(client, agency, **changes)
    assert response.status_code == 201, response.text
    trip_id = UUID(response.json()['id'])
    with app.state.test_session_factory() as db:
        trip = db.get(Trip, trip_id)
        trip.status = 'published'
        trip.published_at = datetime.now(timezone.utc)
        db.commit()
    return trip_id


def claim(client, headers, **params):
    response = client.post('/api/v1/me/reminders/claim', headers=headers, params=params)
    assert response.status_code == 200, response.text
    return response.json()


def event(client, headers, message, name):
    response = client.post(f"/api/v1/me/reminders/{message['id']}/events", headers=headers, json={'event': name})
    assert response.status_code == 200, response.text
    return response.json()


def old_traveler(client, days=51):
    headers = traveler_token(client)
    uid = user_id(client, headers)
    with app.state.test_session_factory() as db:
        db.get(User, uid).created_at = datetime.now(timezone.utc) - timedelta(days=days)
        db.commit()
    return headers, uid


def test_authentication_catalog_and_campaign_admin_controls(reminders):
    client, admin = reminders
    assert client.post('/api/v1/me/reminders/claim').status_code == 401
    assert client.get('/api/v1/me/reminders/preferences').status_code == 401
    assert client.post('/api/v1/me/reminders/features', json={'feature': 'tickets'}).status_code == 401
    for route in ('/reminders', '/reminders/history', '/reminders/audit'):
        assert client.get('/api/v1/admin'+route).status_code == 401
    assert client.post('/api/v1/admin/reminders/preview', json={'email': 'x@example.com', 'campaign_id': 'traveler_ticket', 'actor': 'x'}).status_code == 401
    assert client.patch('/api/v1/admin/reminders/agency_pro', json={}).status_code == 401
    for locale in ('en', 'fr', 'ar'):
        catalog = client.get('/api/v1/reminders/catalog', params={'locale': locale})
        assert catalog.status_code == 200, catalog.text
        assert len(catalog.json()['items']) == len(RULES)
        assert all(item['title'] and item['body'] for item in catalog.json()['items'])
        assert not any('updated_by' in item for item in catalog.json()['items'])
    campaigns = client.get('/api/v1/admin/reminders', headers=admin)
    assert campaigns.status_code == 200, campaigns.text
    assert next(c for c in campaigns.json()['items'] if c['id'] == 'agency_pro')['enabled'] is False


def test_discovery_requires_age_availability_and_no_booking(reminders):
    client, _ = reminders
    only_campaign('traveler_discover')
    traveler, _ = old_traveler(client)
    assert claim(client, traveler)['message'] is None
    agency = agency_token(client)
    trip_id = upcoming_trip(client, agency)
    message = claim(client, traveler, locale='ar')['message']
    assert message['campaign_id'] == 'traveler_discover'
    assert message['title'] != service.copy_for('traveler_discover', 'en')['title']
    assert message['action_path'] == '/traveler'
    event(client, traveler, message, 'abandoned')
    young, _ = old_traveler(client, days=49)
    assert claim(client, young)['message'] is None
    with app.state.test_session_factory() as db:
        db.get(Trip, trip_id).status = 'cancelled'
        db.commit()
    assert claim(client, traveler)['message'] is None


def test_claims_are_leased_and_impression_acknowledgements_are_idempotent(reminders):
    client, _ = reminders
    only_campaign('traveler_discover')
    traveler, uid = old_traveler(client)
    upcoming_trip(client, agency_token(client))
    message = claim(client, traveler)['message']
    assert claim(client, traveler)['message'] is None  # A second device cannot claim it concurrently.
    event(client, traveler, message, 'shown')
    event(client, traveler, message, 'shown')
    event(client, traveler, message, 'clicked')
    event(client, traveler, message, 'clicked')
    assert claim(client, traveler)['message'] is None
    with app.state.test_session_factory() as db:
        row = db.get(ReminderDelivery, UUID(message['id']))
        assert row.impressions == 1
        assert db.query(ReminderEvent).filter_by(delivery_id=row.id, event='shown').count() == 1
        assert db.query(ReminderEvent).filter_by(delivery_id=row.id, event='clicked').count() == 1
        assert db.get(ReminderPreference, uid).last_shown_at is not None


def test_abandoned_and_expired_claims_can_retry_without_counting_an_impression(reminders):
    client, _ = reminders
    only_campaign('traveler_discover')
    traveler, uid = old_traveler(client)
    upcoming_trip(client, agency_token(client))
    first = claim(client, traveler)['message']
    event(client, traveler, first, 'abandoned')
    second = claim(client, traveler)['message']
    assert first['id'] == second['id']
    with app.state.test_session_factory() as db:
        pref = db.get(ReminderPreference, uid)
        pref.reserved_until = datetime.now(timezone.utc) - timedelta(seconds=1)
        db.commit()
    response = client.post(f"/api/v1/me/reminders/{first['id']}/events", headers=traveler, json={'event':'shown'})
    assert response.status_code == 409
    third = claim(client, traveler)['message']
    assert third['id'] == first['id']
    with app.state.test_session_factory() as db:
        assert db.get(ReminderDelivery, UUID(first['id'])).impressions == 0


def test_other_accounts_cannot_acknowledge_or_dismiss_a_reminder(reminders):
    client, _ = reminders
    only_campaign('traveler_discover')
    traveler, _ = old_traveler(client)
    upcoming_trip(client, agency_token(client))
    message = claim(client, traveler)['message']
    other = traveler_token(client)
    for name in ('shown', 'clicked', 'never_again', 'abandoned'):
        assert client.post(f"/api/v1/me/reminders/{message['id']}/events", headers=other, json={'event':name}).status_code == 404
    event(client, traveler, message, 'shown')


def test_never_again_is_saved_per_account_and_preferences_stop_prompts(reminders):
    client, _ = reminders
    only_campaign('traveler_discover')
    traveler, uid = old_traveler(client)
    upcoming_trip(client, agency_token(client))
    disabled = client.patch('/api/v1/me/reminders/preferences', headers=traveler, json={'tips_enabled':False})
    assert disabled.status_code == 200, disabled.text
    assert claim(client, traveler)['message'] is None
    client.patch('/api/v1/me/reminders/preferences', headers=traveler, json={'tips_enabled':True})
    message = claim(client, traveler)['message']
    event(client, traveler, message, 'shown')
    event(client, traveler, message, 'never_again')
    with app.state.test_session_factory() as db:
        pref = db.get(ReminderPreference, uid)
        assert 'traveler_discover' in pref.disabled_campaigns
        pref.last_shown_at = datetime.now(timezone.utc) - timedelta(days=100)
        db.get(ReminderCampaign, 'traveler_discover').max_impressions = 5
        db.get(ReminderDelivery, UUID(message['id'])).shown_at = datetime.now(timezone.utc) - timedelta(days=100)
        db.commit()
    assert claim(client, traveler)['message'] is None


def test_snooze_and_global_frequency_limit(reminders, monkeypatch):
    client, _ = reminders
    only_campaign('traveler_discover')
    traveler, _ = old_traveler(client)
    upcoming_trip(client, agency_token(client))
    with app.state.test_session_factory() as db:
        config = db.get(ReminderCampaign, 'traveler_discover')
        config.max_impressions = 3
        config.cooldown_days = 3
        db.commit()
    now = datetime.now(timezone.utc)
    monkeypatch.setattr(service, 'clock', lambda: now)
    message = claim(client, traveler)['message']
    event(client, traveler, message, 'shown')
    event(client, traveler, message, 'snoozed')
    monkeypatch.setattr(service, 'clock', lambda: now + timedelta(hours=49))
    assert claim(client, traveler)['message'] is None
    monkeypatch.setattr(service, 'clock', lambda: now + timedelta(days=4))
    assert claim(client, traveler)['message']['id'] == message['id']


def test_preview_bypasses_rules_but_does_not_change_real_limits_or_preferences(reminders):
    client, admin = reminders
    traveler = traveler_token(client, email='preview@example.com')
    uid = user_id(client, traveler)
    only_campaign('agency_pro')
    client.patch('/api/v1/me/reminders/preferences', headers=traveler, json={'tips_enabled':False})
    preview = client.post('/api/v1/admin/reminders/preview', headers=admin,
        json={'email':'preview@example.com', 'campaign_id':'traveler_ticket', 'actor':'admin@example.com'})
    assert preview.status_code == 200, preview.text
    response = claim(client, traveler, preview_only=True)
    assert response['preview_until']
    message = response['message']
    assert message['is_test'] is True
    event(client, traveler, message, 'shown')
    event(client, traveler, message, 'never_again')
    with app.state.test_session_factory() as db:
        pref = db.get(ReminderPreference, uid)
        assert pref.last_shown_at is None
        assert pref.disabled_campaigns == '[]'
        assert pref.tips_enabled is False
    real = client.get('/api/v1/admin/reminders/history', headers=admin).json()['items']
    tests = client.get('/api/v1/admin/reminders/history?tests=true', headers=admin).json()['items']
    assert real == [] and len(tests) == 3
    assert client.get('/api/v1/admin/reminders', headers=admin).json()['items'][0]['counts'] == {}
    wrong = client.post('/api/v1/admin/reminders/preview', headers=admin,
        json={'email':'preview@example.com', 'campaign_id':'agency_checkin', 'actor':'admin@example.com'})
    assert wrong.status_code == 422
    missing = client.post('/api/v1/admin/reminders/preview', headers=admin,
        json={'email':'missing@example.com', 'campaign_id':'traveler_ticket', 'actor':'admin@example.com'})
    assert missing.status_code == 404


def test_rule_changes_are_versioned_audited_and_validated(reminders):
    client, admin = reminders
    data = client.get('/api/v1/admin/reminders', headers=admin).json()['items']
    config = next(c for c in data if c['id'] == 'traveler_discover')
    body = {key: config[key] for key in ('enabled','push_enabled','priority','cooldown_days','max_impressions','threshold_days')}
    body.update(expected_version=config['version'], actor='admin@example.com', enabled=False)
    result = client.patch('/api/v1/admin/reminders/traveler_discover', headers=admin, json=body)
    assert result.status_code == 200, result.text
    assert result.json()['version'] == 2
    assert client.patch('/api/v1/admin/reminders/traveler_discover', headers=admin, json=body).status_code == 409
    assert client.patch('/api/v1/admin/reminders/traveler_discover', headers=admin, json={**body,'expected_version':2,'threshold_days':1}).status_code == 422
    audit = client.get('/api/v1/admin/reminders/audit', headers=admin).json()['items']
    assert len(audit) == 1 and audit[0]['actor'] == 'admin@example.com'


def test_discovery_push_requires_opt_in_and_is_queued_only_once(reminders):
    client, _ = reminders
    only_campaign('traveler_discover')
    traveler, uid = old_traveler(client)
    upcoming_trip(client, agency_token(client))
    client.get('/api/v1/me/reminders/preferences', headers=traveler)
    with app.state.test_session_factory() as db:
        db.add(PushDevice(user_id=uid, fcm_token='test-token-not-real', platform='android'))
        db.commit()
        assert service.enqueue_discovery_reminders(db) == 0
    response = client.patch('/api/v1/me/reminders/preferences', headers=traveler, json={'discovery_push_enabled':True, 'locale':'fr'})
    assert response.status_code == 200, response.text
    with app.state.test_session_factory() as db:
        assert service.enqueue_discovery_reminders(db) == 1
        assert service.enqueue_discovery_reminders(db) == 0
        notification = db.scalar(select(Notification).where(Notification.notification_type == 'trip_discovery'))
        assert notification.recipient_user_id == uid
        assert notification.title == service.copy_for('traveler_discover','fr')['title']
        assert db.query(PushDelivery).filter_by(notification_id=notification.id).count() == 1
    assert claim(client, traveler)['message'] is None


def test_checkin_ticket_cancellation_and_completed_memories_rules(reminders):
    client, _ = reminders
    agency = agency_token(client)
    traveler = traveler_token(client)
    trip_id, form = publish_trip_with_form(client, agency)
    submitted = client.post(f'/api/v1/trips/{trip_id}/reservations', headers=traveler, json=reservation_payload(form))
    assert submitted.status_code == 201, submitted.text
    rid = submitted.json()['id']
    assert client.post(f'/api/v1/agency/reservations/{rid}/decision', headers=agency, json={'decision':'confirm'}).status_code == 200
    now = datetime.now(timezone.utc)
    with app.state.test_session_factory() as db:
        trip = db.get(Trip, UUID(trip_id))
        trip.starts_at = now + timedelta(hours=12)
        trip.ends_at = now + timedelta(days=2)
        db.commit()
    only_campaign('agency_checkin')
    checkin = claim(client, agency)['message']
    assert checkin['action_path'].endswith('/check-in')
    event(client, agency, checkin, 'abandoned')
    with app.state.test_session_factory() as db:
        db.add(TripCheckinSession(trip_id=UUID(trip_id), started_at=now, started_by_user_id=user_id(client, agency)))
        db.commit()
    assert claim(client, agency)['message'] is None
    only_campaign('traveler_ticket')
    ticket = claim(client, traveler)['message']
    assert ticket['action_path'] == f'/traveler/reservations/{rid}/ticket'
    event(client, traveler, ticket, 'abandoned')
    with app.state.test_session_factory() as db:
        db.get(Reservation, UUID(rid)).status = 'cancellation_requested'
        db.commit()
    assert claim(client, traveler)['message'] is None
    with app.state.test_session_factory() as db:
        db.get(Reservation, UUID(rid)).status = 'confirmed'
        trip = db.get(Trip, UUID(trip_id))
        trip.starts_at = now - timedelta(days=5)
        trip.ends_at = now - timedelta(days=2)
        db.commit()
    only_campaign('agency_memories')
    memories = claim(client, agency)['message']
    assert memories['action_path'].endswith('/memories')
    event(client, agency, memories, 'abandoned')
    with app.state.test_session_factory() as db:
        db.add(TripMemories(trip_id=UUID(trip_id), folder_url='https://drive.google.com/drive/folders/example',folder_id='example'))
        db.commit()
    assert claim(client, agency)['message'] is None
    only_campaign('traveler_memories')
    assert claim(client, traveler)['message']['action_path'] == f'/traveler/trips/{trip_id}/memories'


def test_feature_use_suppresses_first_time_guidance_and_completed_bookings_stop_discovery(reminders):
    client, _ = reminders
    agency = agency_token(client)
    traveler, _ = old_traveler(client)
    trip_id, form = publish_trip_with_form(client, agency)
    only_campaign('traveler_discover')
    discovery = claim(client, traveler)['message']
    event(client, traveler, discovery, 'abandoned')
    response = client.post(f'/api/v1/trips/{trip_id}/reservations', headers=traveler, json=reservation_payload(form))
    assert response.status_code == 201, response.text
    assert claim(client, traveler)['message'] is None  # Even a pending booking avoids an irrelevant nudge.
    only_campaign('agency_sharing')
    assert client.post('/api/v1/me/reminders/features', headers=agency, json={'feature':'sharing'}).status_code == 200
    assert claim(client, agency)['message'] is None


def test_preview_can_be_replaced_and_ended_without_waiting(reminders):
    client, admin = reminders
    traveler = traveler_token(client, email='instant-preview@example.com')
    base = {'email':'instant-preview@example.com', 'actor':'admin@example.com'}
    assert client.post('/api/v1/admin/reminders/preview', headers=admin, json={**base,'campaign_id':'traveler_ticket'}).status_code == 200
    first = claim(client, traveler)['message']
    assert client.post('/api/v1/admin/reminders/preview', headers=admin, json={**base,'campaign_id':'traveler_companions'}).status_code == 200
    second = claim(client, traveler)['message']
    assert second['campaign_id'] == 'traveler_companions' and second['id'] != first['id']
    result = client.post('/api/v1/admin/reminders/end-preview', headers=admin, json=base)
    assert result.status_code == 200, result.text
    response = claim(client, traveler, preview_only=True)
    assert response['message'] is None and response['preview_until'] is None


def test_cancellation_between_claim_and_draw_rejects_the_stale_prompt(reminders):
    client, _ = reminders
    only_campaign('traveler_discover')
    traveler, _ = old_traveler(client)
    trip_id = upcoming_trip(client, agency_token(client))
    message = claim(client, traveler)['message']
    with app.state.test_session_factory() as db:
        db.get(Trip, trip_id).status = 'cancelled'
        db.commit()
    response = client.post(f"/api/v1/me/reminders/{message['id']}/events", headers=traveler, json={'event':'shown'})
    assert response.status_code == 409
    event(client, traveler, message, 'abandoned')
    with app.state.test_session_factory() as db:
        assert db.get(ReminderDelivery, UUID(message['id'])).impressions == 0


def test_form_discovery_stops_after_advanced_fields_and_sharing_records_completion(reminders):
    client, _ = reminders
    agency = agency_token(client)
    trip_id, _ = publish_trip_with_form(client, agency)
    only_campaign('agency_forms')
    with app.state.test_session_factory() as db:
        fields = list(db.scalars(select(TripFormField).join(TripFormVersion, TripFormVersion.id == TripFormField.form_version_id)
            .where(TripFormVersion.trip_id == UUID(trip_id))))
        for field in fields:
            field.field_type = 'single_choice'
        db.commit()
    assert claim(client, agency)['message'] is None
    only_campaign('agency_sharing')
    message = claim(client, agency)['message']
    assert message['campaign_id'] == 'agency_sharing'
    event(client, agency, message, 'shown')
    assert client.post('/api/v1/me/reminders/features', headers=agency, json={'feature':'sharing'}).status_code == 200
    with app.state.test_session_factory() as db:
        assert db.get(ReminderDelivery, UUID(message['id'])).completed is True


def test_companion_tip_is_once_per_account_and_requires_suitable_trips(reminders):
    client, _ = reminders
    only_campaign('traveler_companions')
    traveler, _ = old_traveler(client, days=61)
    agency = agency_token(client)
    upcoming_trip(client, agency)
    assert claim(client, traveler)['message'] is None
    upcoming_trip(client, agency, allow_companions=True, max_participants_per_reservation=3)
    message = claim(client, traveler)['message']
    assert message['campaign_id'] == 'traveler_companions'
    event(client, traveler, message, 'shown')
    with app.state.test_session_factory() as db:
        row = db.get(ReminderDelivery, UUID(message['id']))
        row.shown_at = datetime.now(timezone.utc) - timedelta(days=20)
        db.get(ReminderPreference, row.user_id).last_shown_at = row.shown_at
        db.commit()
    assert claim(client, traveler)['message'] is None


def test_verification_and_pro_follow_account_state_and_opt_outs(reminders):
    client, _ = reminders
    agency = agency_token(client)
    uid = user_id(client, agency)
    upcoming_trip(client, agency)
    only_campaign('agency_verification')
    with app.state.test_session_factory() as db:
        profile = db.scalar(select(AgencyProfile).where(AgencyProfile.owner_user_id == uid))
        profile.verification_status = 'unverified'
        profile.verification_reminders_dismissed = True
        db.commit()
    assert claim(client, agency)['message'] is None
    only_campaign('agency_pro')
    with app.state.test_session_factory() as db:
        db.get(User, uid).created_at = datetime.now(timezone.utc) - timedelta(days=20)
        db.commit()
    assert client.patch('/api/v1/me/reminders/preferences', headers=agency, json={'offers_enabled':False}).status_code == 200
    assert claim(client, agency)['message'] is None
    client.patch('/api/v1/me/reminders/preferences', headers=agency, json={'offers_enabled':True})
    message = claim(client, agency)['message']
    assert message['action_path'] == '/agency/billing'
    event(client, agency, message, 'abandoned')
    with app.state.test_session_factory() as db:
        profile = db.scalar(select(AgencyProfile).where(AgencyProfile.owner_user_id == uid))
        profile.plan_tier = 'pro'
        profile.plan_expires_at = datetime.now(timezone.utc) + timedelta(days=30)
        db.commit()
    assert claim(client, agency)['message'] is None


def test_guest_controls_and_unsupported_push_rules_are_validated(reminders):
    client, admin = reminders
    configs = client.get('/api/v1/admin/reminders', headers=admin).json()['items']
    guest = next(c for c in configs if c['id'] == 'guest_signup')
    payload = {key: guest[key] for key in ('enabled','push_enabled','priority','cooldown_days','max_impressions','threshold_days','threshold_count')}
    payload.update(expected_version=guest['version'], actor='admin@example.com', threshold_count=7)
    assert client.patch('/api/v1/admin/reminders/guest_signup', headers=admin, json=payload).status_code == 200
    assert client.get('/api/v1/reminders/catalog').json()['guest']['minimum_trip_views'] == 7
    payload.update(expected_version=2, push_enabled=True)
    assert client.patch('/api/v1/admin/reminders/guest_signup', headers=admin, json=payload).status_code == 422


def test_another_trip_reminder_is_not_starved_by_an_earlier_snoozed_trip(reminders, monkeypatch):
    client, _ = reminders
    agency = agency_token(client)
    now = datetime.now(timezone.utc)
    trip_ids = []
    for hours in (12, 14):
        traveler = traveler_token(client)
        trip_id, form = publish_trip_with_form(client, agency)
        created = client.post(f'/api/v1/trips/{trip_id}/reservations', headers=traveler, json=reservation_payload(form))
        assert created.status_code == 201, created.text
        rid = created.json()['id']
        assert client.post(f'/api/v1/agency/reservations/{rid}/decision', headers=agency, json={'decision':'confirm'}).status_code == 200
        with app.state.test_session_factory() as db:
            trip = db.get(Trip, UUID(trip_id))
            trip.starts_at = now + timedelta(hours=hours)
            trip.ends_at = now + timedelta(days=5)
            db.commit()
        trip_ids.append(trip_id)
    only_campaign('agency_checkin')
    monkeypatch.setattr(service, 'clock', lambda: now)
    first = claim(client, agency)['message']
    assert trip_ids[0] in first['action_path']
    event(client, agency, first, 'shown')
    event(client, agency, first, 'snoozed')
    monkeypatch.setattr(service, 'clock', lambda: now + timedelta(hours=49))
    second = claim(client, agency)['message']
    assert trip_ids[1] in second['action_path']
    event(client, agency, second, 'shown')
