from datetime import datetime, timedelta, timezone
from uuid import UUID

import pytest
from sqlalchemy import select
from app.db.models import AgencyProfile, Notification
from app.db.models_reminders import ReminderCampaign, ReminderDelivery, ReminderPreference
from app.main import app
from app.modules.reminders import service
from app.modules.reminders.push_reminders import enqueue_reminders, notification_is_current
from test_reminders_api import reminders as reminders, only_campaign, user_id, claim, event
from test_reservations_api import client as client, agency_token, traveler_token
from test_reminder_push import device


def setup_agency(reminders, monkeypatch, days=2):
    client, admin = reminders
    now = datetime.now(timezone.utc).replace(microsecond=0)
    monkeypatch.setattr(service, 'clock', lambda: now)
    headers = agency_token(client)
    uid = user_id(client, headers)
    with app.state.test_session_factory() as db:
        agency = db.scalar(select(AgencyProfile).where(AgencyProfile.owner_user_id == uid))
        agency.plan_tier = 'pro'
        agency.plan_expires_at = now + timedelta(days=days)
        aid = agency.id
        db.commit()
    only_campaign('agency_pro_expiry')
    return client, admin, headers, uid, aid, now


def test_three_day_in_app_reminder_needs_no_trips_and_links_to_renewal(reminders, monkeypatch):
    client, _, headers, _, aid, _ = setup_agency(reminders, monkeypatch)
    message = claim(client, headers, locale='fr')['message']
    assert message['campaign_id'] == 'agency_pro_expiry'
    assert message['action_path'] == '/agency/billing'
    assert message['title'] == service.copy_for('agency_pro_expiry','fr')['title']
    assert len(message['context_label'].split('/')[-1]) == 4
    event(client, headers, message, 'shown')
    assert claim(client, headers)['message'] is None
    with app.state.test_session_factory() as db:
        assert db.get(AgencyProfile, aid).plan_tier == 'pro'  # Guidance never changes the plan.


@pytest.mark.parametrize('days,tier,expected', [(4,'pro',False),(3,'pro',True),(0,'pro',False),(-1,'pro',False),(2,'simple',False)])
def test_eligibility_boundaries_and_simple_accounts(reminders,monkeypatch,days,tier,expected):
    client, _, headers, _, aid, _ = setup_agency(reminders,monkeypatch,days)
    with app.state.test_session_factory() as db:
        db.get(AgencyProfile,aid).plan_tier=tier
        db.commit()
    assert (claim(client,headers)['message'] is not None) is expected


@pytest.mark.parametrize('change',['renewed','expired','downgraded','removed'])
def test_queued_push_is_invalidated_when_plan_changes(reminders,monkeypatch,change):
    _, _, _, uid, aid, now = setup_agency(reminders,monkeypatch)
    device(uid)
    with app.state.test_session_factory() as db:
        assert enqueue_reminders(db)==1
        assert enqueue_reminders(db)==0
        notification=db.scalar(select(Notification).where(Notification.notification_type=='contextual_reminder'))
        assert notification.related_trip_id is None and notification.related_reservation_id is None
        assert notification_is_current(db,notification)
        assert set(notification.data_json['localized_copy'])=={'en','fr','ar'}
        agency=db.get(AgencyProfile,aid)
        if change=='renewed': agency.plan_expires_at=now+timedelta(days=32)
        elif change=='expired': agency.plan_expires_at=now-timedelta(seconds=1)
        elif change=='downgraded': agency.plan_tier='simple'
        else: agency.removed_at=now
        db.commit()
        assert not notification_is_current(db,notification)


def test_new_expiry_period_has_its_own_scope_and_old_push_stays_invalid(reminders,monkeypatch):
    _, _, _, uid, aid, now = setup_agency(reminders,monkeypatch)
    device(uid)
    with app.state.test_session_factory() as db:
        assert enqueue_reminders(db)==1
        old=db.scalar(select(Notification).where(Notification.notification_type=='contextual_reminder'))
        db.get(AgencyProfile,aid).plan_expires_at=now+timedelta(days=32)
        db.commit()
        monkeypatch.setattr(service,'clock',lambda: now+timedelta(days=30))
        assert enqueue_reminders(db)==1
        assert enqueue_reminders(db)==0
        assert not notification_is_current(db,old)
        deliveries=list(db.scalars(select(ReminderDelivery)))
        assert len(deliveries)==2 and deliveries[0].scope_key != deliveries[1].scope_key


def test_preferences_dashboard_preview_and_traveler_access(reminders,monkeypatch):
    client, admin, headers, uid, _, _ = setup_agency(reminders,monkeypatch)
    device(uid)
    client.patch('/api/v1/me/reminders/preferences',headers=headers,json={'tips_enabled':False})
    assert claim(client,headers)['message'] is None
    with app.state.test_session_factory() as db:
        assert enqueue_reminders(db)==0
    traveler=traveler_token(client)
    assert claim(client,traveler)['message'] is None
    configs=client.get('/api/v1/admin/reminders',headers=admin).json()['items']
    config=next(c for c in configs if c['id']=='agency_pro_expiry')
    assert config['supports_push'] and config['threshold_days']==3
    body={k:config[k] for k in ('enabled','push_enabled','priority','cooldown_days','max_impressions','threshold_days','threshold_count')}
    body.update(expected_version=config['version'],actor='admin@example.com',threshold_days=0)
    assert client.patch('/api/v1/admin/reminders/agency_pro_expiry',headers=admin,json=body).status_code==422
    with app.state.test_session_factory() as db:
        email=db.get(AgencyProfile, db.scalar(select(AgencyProfile.id).where(AgencyProfile.owner_user_id==uid))).owner.email
    preview=client.post('/api/v1/admin/reminders/preview',headers=admin,json={'email':email,'campaign_id':'agency_pro_expiry','actor':'admin@example.com'})
    assert preview.status_code==200,preview.text
    assert claim(client,headers)['message']['is_test'] is True
