from datetime import datetime, timedelta, timezone
from uuid import UUID, uuid4

from app.db.models import AgencyProfile
from app.db.models_files import FileAsset
from app.db.models_reservations import Reservation, TripFormVersion
from app.db.models_trips import Trip, TripMedia, TripMemories
from app.main import app
from test_reservations_api import agency_token, create_trip, traveler_token
from test_reservations_api import client as client  # noqa: F401


def test_history_is_private_paginated_and_only_includes_joined_ended_trips(client):
    agency = agency_token(client)
    traveler = traveler_token(client)
    other = traveler_token(client)
    owner_id = UUID(client.get('/api/v1/me', headers=agency).json()['user_id'])
    user_id = UUID(client.get('/api/v1/me', headers=traveler).json()['user_id'])
    other_id = UUID(client.get('/api/v1/me', headers=other).json()['user_id'])
    agency_id = UUID(client.get('/api/v1/agency/me', headers=agency).json()['agency_id'])
    cases = [
        ('confirmed', 'published', True, False, user_id),
        ('confirmed', 'completed', True, False, user_id),
        ('cancellation_requested', 'archived', True, False, user_id),
        ('pending_review', 'published', True, False, user_id),
        ('rejected', 'published', True, False, user_id),
        ('cancelled_by_traveler', 'published', True, False, user_id),
        ('confirmed', 'published', False, False, user_id),
        ('confirmed', 'cancelled', True, False, user_id),
        ('confirmed', 'published', True, True, user_id),
        ('confirmed', 'published', True, False, other_id),
    ]
    trip_ids = [UUID(create_trip(client, agency).json()['id']) for _ in cases]
    now = datetime.now(timezone.utc)
    with app.state.test_session_factory() as db:
        for index, (booking_status, trip_status, ended, removed, booker) in enumerate(cases):
            trip_id = trip_ids[index]
            trip = db.get(Trip, trip_id)
            trip.starts_at = now + timedelta(days=-30 if ended else 10)
            trip.ends_at = now + timedelta(days=-index-1 if ended else 12)
            trip.status = trip_status
            trip.published_at = now - timedelta(days=40)
            trip.removed_at = now if removed else None
            form_id = uuid4()
            db.add(TripFormVersion(
                id=form_id, trip_id=trip_id, version_number=1, title='Registration',
                version_status='draft', is_current=False, created_by_user_id=owner_id,
            ))
            db.add(Reservation(
                id=uuid4(), reference_code=f'HISTORY-{index}', trip_id=trip_id,
                form_version_id=form_id, booker_user_id=booker, status=booking_status,
                seat_count=1, cancelled_at=now if booking_status == 'cancelled_by_traveler' else None,
            ))
        logo_id, cover_id = uuid4(), uuid4()
        for file_id, purpose, visibility in [(logo_id, 'agency_logo', 'private'), (cover_id, 'trip_image', 'public')]:
            db.add(FileAsset(
                id=file_id, uploaded_by_user_id=owner_id, storage_provider='cloudinary',
                bucket_name='safra-test', object_key=f'history/{file_id}',
                original_filename='image.jpg', mime_type='image/jpeg', size_bytes=1024,
                purpose=purpose, visibility=visibility, asset_status='active',
            ))
        db.get(AgencyProfile, agency_id).logo_asset_id = logo_id
        db.add(TripMedia(id=uuid4(), trip_id=trip_ids[0], file_asset_id=cover_id, is_cover=True, sort_order=0))
        db.add(TripMemories(
            trip_id=trip_ids[0], folder_id='sampleFolder12345',
            folder_url='https://drive.google.com/drive/folders/sampleFolder12345',
            access_status='unchecked',
        ))
        db.commit()

    assert client.get('/api/v1/me/trip-history').status_code == 401
    assert client.get('/api/v1/me/trip-history', headers=agency).status_code == 403
    found = []
    for offset in range(3):
        response = client.get('/api/v1/me/trip-history', headers=traveler, params={'limit': 1, 'offset': offset})
        assert response.status_code == 200, response.text
        page = response.json()
        assert page['total'] == 3
        assert page['has_more'] is (offset < 2)
        item = page['items'][0]
        found.append(UUID(item['trip_id']))
        assert item['agency_id'] == str(agency_id)
        assert item['agency_name'] == 'Agency'
        assert item['price_per_person_dzd'] == '10000.00'
        assert item['departure_location'] == 'Station'
        assert item['destination_location'] == 'Town'
        assert '/image/authenticated/' in item['agency_logo_url']
        assert 'owner_date_of_birth' not in item
        assert 'booker_user_id' not in item
        if offset == 0:
            assert item['has_memories'] is True
            assert item['cover_image_url'].startswith('https://')
        else:
            assert item['has_memories'] is False
    assert found == trip_ids[:3]
    other_history = client.get('/api/v1/me/trip-history', headers=other).json()
    assert other_history['total'] == 1
    assert other_history['items'][0]['trip_id'] == str(trip_ids[-1])
    assert client.get('/api/v1/me/trip-history?limit=0', headers=traveler).status_code == 422
    assert client.get('/api/v1/me/trip-history?offset=-1', headers=traveler).status_code == 422

    with app.state.test_session_factory() as db:
        db.get(AgencyProfile, agency_id).removed_at = now
        db.delete(db.get(TripMemories, trip_ids[0]))
        db.commit()
    updated = client.get('/api/v1/me/trip-history', headers=traveler).json()['items'][0]
    assert updated['agency_id'] is None
    assert updated['agency_logo_url'] is None
    assert updated['has_memories'] is False


def test_history_empty_for_new_traveler(client):
    traveler = traveler_token(client)
    response = client.get('/api/v1/me/trip-history', headers=traveler)
    assert response.status_code == 200
    assert response.json() == {'items': [], 'total': 0, 'has_more': False, 'limit': 20, 'offset': 0}
