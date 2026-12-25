from datetime import datetime, timedelta, timezone
from uuid import UUID, uuid4

import pytest
from sqlalchemy import select

from app.db.models import AgencyProfile, Notification, User
from app.db.models_notifications import PushDelivery, PushDevice
from app.db.models_reminders import ReminderCampaign, ReminderDelivery, ReminderEvent, ReminderPreference
from app.db.models_reservations import Reservation, TripCheckinSession
from app.db.models_trips import Trip, TripMemories
from app.main import app
from app.modules.notifications import push_delivery
from app.modules.reminders import service
from app.modules.reminders.push_reminders import enqueue_reminders, notification_is_current
from test_reminders_api import reminders as reminders  # noqa: PLC0414
from test_reminders_api import only_campaign, user_id
from test_reservations_api import agency_token, traveler_token, publish_trip_with_form, reservation_payload
from test_reservations_api import client as client  # noqa: PLC0414


def booked_trip(client, agency, traveler, *, past=False):
    trip_id, form = publish_trip_with_form(client, agency)
    result = client.post(f'/api/v1/trips/{trip_id}/reservations', headers=traveler, json=reservation_payload(form))
    assert result.status_code == 201, result.text
    reservation_id = result.json()['id']
    result = client.post(f'/api/v1/agency/reservations/{reservation_id}/decision', headers=agency, json={'decision':'confirm'})
    assert result.status_code == 200, result.text
    now = datetime.now(timezone.utc)
    with app.state.test_session_factory() as db:
        trip = db.get(Trip, UUID(trip_id))
        trip.starts_at = now - timedelta(days=4) if past else now + timedelta(hours=12)
        trip.ends_at = now - timedelta(days=2) if past else now + timedelta(days=4)
        db.commit()
    return UUID(trip_id), UUID(reservation_id)


def device(uid):
    with app.state.test_session_factory() as db:
        row = PushDevice(user_id=uid, fcm_token=f'not-a-real-token-{uuid4()}', platform='android')
        db.add(row)
        db.commit()
        return row.id


def setup_context(reminders, key, monkeypatch):
    client, admin = reminders
    monkeypatch.setattr(push_delivery, '_firebase_app', lambda: None)
    agency = agency_token(client)
    traveler = traveler_token(client)
    trip_id, rid = booked_trip(client, agency, traveler, past=key == 'agency_memories')
    target = traveler if key == 'traveler_ticket' else agency
    uid = user_id(client, target)
    did = device(uid)
    only_campaign(key)
    return client, admin, agency, traveler, target, uid, did, trip_id, rid


@pytest.mark.parametrize('key', ['agency_checkin', 'agency_memories', 'traveler_ticket'])
def test_suitable_reminders_queue_localized_canonical_push_once(reminders, monkeypatch, key):
    client, _, _, _, target, uid, _, trip_id, rid = setup_context(reminders, key, monkeypatch)
    assert client.patch('/api/v1/me/reminders/preferences', headers=target, json={'locale':'ar'}).status_code == 200
    with app.state.test_session_factory() as db:
        assert service.enqueue_scheduled_reminders(db) == 1
        assert service.enqueue_scheduled_reminders(db) == 0
        notification = db.scalar(select(Notification).where(Notification.notification_type == 'contextual_reminder'))
        data = notification.data_json
        assert notification.recipient_user_id == uid and notification.related_trip_id == trip_id
        assert notification.related_reservation_id == (rid if key == 'traveler_ticket' else None)
        assert data['campaign_id'] == key and data['action_path'].startswith('/traveler' if key == 'traveler_ticket' else '/agency')
        assert set(data['localized_copy']) == {'en','fr','ar'}
        assert notification.title == data['localized_copy']['ar']['title']
        assert notification.body == data['localized_copy']['ar']['body']
        assert notification.body.startswith(data['context_label']+'\n')
        delivery = db.get(ReminderDelivery, UUID(data['reminder_id']))
        assert delivery.completed is True and delivery.impressions == 0 and delivery.is_test is False
        assert db.query(ReminderEvent).filter_by(delivery_id=delivery.id,event='push_queued').count() == 1
        assert db.query(PushDelivery).filter_by(notification_id=notification.id).count() == 1
        assert db.get(ReminderPreference,uid).last_shown_at is not None
        assert notification_is_current(db,notification) is True
    assert client.post('/api/v1/me/reminders/claim',headers=target).json()['message'] is None


@pytest.mark.parametrize('change', ['cancelled','removed','expired','checkin_started','tips_off','rule_paused','push_off','user_suspended','device_revoked'])
def test_send_and_retry_recheck_live_eligibility(reminders, monkeypatch, change):
    _, _, _, _, _, uid, did, trip_id, _ = setup_context(reminders,'agency_checkin',monkeypatch)
    with app.state.test_session_factory() as db:
        assert enqueue_reminders(db) == 1
        push = db.scalar(select(PushDelivery))
        push.status = 'sending'
        pid = push.id
        now = datetime.now(timezone.utc)
        if change == 'cancelled': db.get(Trip,trip_id).status='cancelled'
        elif change == 'removed': db.get(Trip,trip_id).removed_at=now
        elif change == 'expired': db.get(Trip,trip_id).starts_at=now-timedelta(minutes=1)
        elif change == 'checkin_started': db.add(TripCheckinSession(trip_id=trip_id,started_at=now,started_by_user_id=uid))
        elif change == 'tips_off': db.get(ReminderPreference,uid).tips_enabled=False
        elif change == 'rule_paused': db.get(ReminderCampaign,'agency_checkin').enabled=False
        elif change == 'push_off': db.get(ReminderCampaign,'agency_checkin').push_enabled=False
        elif change == 'user_suspended': db.get(User,uid).account_status='suspended'
        elif change == 'device_revoked': db.get(PushDevice,did).revoked_at=now
        db.commit()
    sent=[]
    monkeypatch.setattr(push_delivery,'SessionLocal',app.state.test_session_factory)
    monkeypatch.setattr(push_delivery.messaging,'send',lambda *a,**kw: sent.append(a[0]))
    push_delivery._deliver(pid,object())
    assert sent == []
    with app.state.test_session_factory() as db:
        push=db.get(PushDelivery,pid)
        assert push.status == 'skipped'
        assert db.get(Notification,push.notification_id).push_status == 'skipped'


@pytest.mark.parametrize('key,change', [('agency_memories','folder_shared'),('traveler_ticket','cancellation_requested'),('traveler_ticket','tickets_used')])
def test_completed_feature_or_suspended_ticket_invalidates_a_queued_message(reminders,monkeypatch,key,change):
    _,_,_,_,_,uid,_,trip_id,rid=setup_context(reminders,key,monkeypatch)
    with app.state.test_session_factory() as db:
        assert enqueue_reminders(db) == 1
        notification=db.scalar(select(Notification).where(Notification.notification_type=='contextual_reminder'))
        if change=='folder_shared': db.add(TripMemories(trip_id=trip_id,folder_id='test',folder_url='https://drive.google.com/drive/folders/test'))
        elif change=='cancellation_requested': db.get(Reservation,rid).status='cancellation_requested'
        else: db.get(ReminderPreference,uid).used_features='["tickets"]'
        db.commit()
        assert notification_is_current(db,notification) is False


def test_valid_push_has_ttl_compact_data_and_high_priority(reminders,monkeypatch):
    _,_,_,_,_,_,_,trip_id,_=setup_context(reminders,'agency_checkin',monkeypatch)
    with app.state.test_session_factory() as db:
        assert enqueue_reminders(db)==1
        notification=db.scalar(select(Notification).where(Notification.notification_type=='contextual_reminder'))
        push=db.scalar(select(PushDelivery).where(PushDelivery.notification_id==notification.id))
        push.status='sending'
        pid=push.id
        # A reschedule must shorten both the last-minute guard and platform expiry.
        db.get(Trip,trip_id).starts_at=datetime.now(timezone.utc)+timedelta(hours=1)
        expected_expiry=int(db.get(Trip,trip_id).starts_at.timestamp())
        db.commit()
    sent=[]
    monkeypatch.setattr(push_delivery,'SessionLocal',app.state.test_session_factory)
    monkeypatch.setattr(push_delivery.messaging,'send',lambda message,**kw: sent.append(message))
    push_delivery._deliver(pid,object())
    assert len(sent)==1
    message=sent[0]
    assert message.android.priority=='high'
    assert timedelta() < message.android.ttl <= timedelta(hours=1)
    assert int(message.apns.headers['apns-expiration'])==expected_expiry
    assert message.data['type']=='contextual_reminder' and message.data['campaign_id']=='agency_checkin'
    assert message.data['trip_id']==str(trip_id)
    assert 'localized_copy' not in message.data
    with app.state.test_session_factory() as db:
        assert db.get(PushDelivery,pid).status=='sent'


def test_optional_reminders_respect_global_gap_and_cannot_send_guest_or_marketing_push(reminders,monkeypatch):
    client,_,_,_,target,uid,_,_,_=setup_context(reminders,'agency_memories',monkeypatch)
    claimed=client.post('/api/v1/me/reminders/claim',headers=target).json()['message']
    assert claimed
    assert client.post(f"/api/v1/me/reminders/{claimed['id']}/events",headers=target,json={'event':'shown'}).status_code==200
    with app.state.test_session_factory() as db:
        assert enqueue_reminders(db)==0
        pref=db.get(ReminderPreference,uid)
        pref.last_shown_at=datetime.now(timezone.utc)-timedelta(days=4)
        delivery=db.get(ReminderDelivery,UUID(claimed['id']))
        delivery.shown_at=pref.last_shown_at
        db.commit()
        assert enqueue_reminders(db)==1
    only_campaign('agency_pro')
    with app.state.test_session_factory() as db:
        db.get(ReminderCampaign,'agency_pro').push_enabled=True
        db.get(ReminderCampaign,'guest_signup').enabled=True
        db.get(ReminderCampaign,'guest_signup').push_enabled=True
        db.commit()
        assert enqueue_reminders(db)==0


def test_preview_session_never_queues_real_push(reminders,monkeypatch):
    client,admin,_,_,target,_,_,_,_=setup_context(reminders,'agency_checkin',monkeypatch)
    email=client.get('/api/v1/me',headers=target).json()['email']
    preview=client.post('/api/v1/admin/reminders/preview',headers=admin,json={'email':email,'campaign_id':'agency_checkin','actor':'admin@example.com'})
    assert preview.status_code==200,preview.text
    with app.state.test_session_factory() as db:
        assert enqueue_reminders(db)==0
        assert db.query(PushDelivery).count()==0


def test_individual_push_open_is_owned_idempotent_and_read_all_does_not_count(reminders,monkeypatch):
    client,_,_,traveler,target,_,_,_,_=setup_context(reminders,'agency_checkin',monkeypatch)
    with app.state.test_session_factory() as db:
        assert enqueue_reminders(db)==1
        notification=db.scalar(select(Notification).where(Notification.notification_type=='contextual_reminder'))
        nid=notification.id
        did=UUID(notification.data_json['reminder_id'])
    assert client.patch(f'/api/v1/me/notifications/{nid}/read',headers=traveler).status_code==404
    assert client.post('/api/v1/me/notifications/read-all',headers=target).status_code==200
    with app.state.test_session_factory() as db:
        assert db.query(ReminderEvent).filter_by(delivery_id=did,event='push_opened').count()==0
    for _ in range(2):
        response=client.patch(f'/api/v1/me/notifications/{nid}/read',headers=target)
        assert response.status_code==200,response.text
    with app.state.test_session_factory() as db:
        assert db.query(ReminderEvent).filter_by(delivery_id=did,event='push_opened').count()==1
        assert db.get(ReminderDelivery,did).clicked_at is not None


def test_a_contacted_trip_does_not_starve_the_next_eligible_trip(reminders,monkeypatch):
    client,_,agency,_,_,uid,_,first,_=setup_context(reminders,'agency_memories',monkeypatch)
    traveler=traveler_token(client)
    second,_=booked_trip(client,agency,traveler,past=True)
    now=datetime.now(timezone.utc)
    monkeypatch.setattr(service,'clock',lambda:now)
    with app.state.test_session_factory() as db:
        assert enqueue_reminders(db)==1
        first_notification=db.scalar(select(Notification).where(Notification.notification_type=='contextual_reminder'))
        contacted=first_notification.related_trip_id
        assert contacted in (first,second)
    monkeypatch.setattr(service,'clock',lambda:now+timedelta(days=4))
    with app.state.test_session_factory() as db:
        assert enqueue_reminders(db)==1
        notifications=list(db.scalars(select(Notification).where(Notification.notification_type=='contextual_reminder')))
        assert {n.related_trip_id for n in notifications}=={first,second}
        assert enqueue_reminders(db)==0


def test_provider_suspension_and_mismatched_destination_cancel_ticket_push(reminders,monkeypatch):
    _,_,agency,_,_,_,_,trip_id,_=setup_context(reminders,'traveler_ticket',monkeypatch)
    with app.state.test_session_factory() as db:
        assert enqueue_reminders(db)==1
        notification=db.scalar(select(Notification).where(Notification.notification_type=='contextual_reminder'))
        original=notification.related_trip_id
        notification.related_trip_id=uuid4()
        assert notification_is_current(db,notification) is False
        notification.related_trip_id=original
        profile=db.get(AgencyProfile,db.get(Trip,trip_id).agency_id)
        db.get(User,profile.owner_user_id).account_status='suspended'
        db.commit()
        assert notification_is_current(db,notification) is False
