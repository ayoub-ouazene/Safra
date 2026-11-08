# Safra MVP Requirements Traceability

| Requirement | Data/API area | Flutter feature | Test focus |
|---|---|---|---|
| Traveler registration/login | users, traveler_profiles, sessions | `auth` | validation, token lifecycle |
| Agency registration/login | users, agency_profiles, sessions | `auth`, agency profile | default unverified, ownership |
| Manual agency verified state | agency_profiles.verification_status | agency profile badge display | verified/unverified mapping |
| Browse published trips | trips, trip_media | `explore` | only published trips returned |
| Search/filter | trips indexes and list API | `search` | filters combine correctly |
| Trip details | trips, trip_media, agency_profiles | `trip_details` | image and agency visibility |
| Dynamic form builder | trip_form_versions, trip_form_fields | agency side / form builder | field types, required rules |
| Render dynamic registration form | same + API form endpoint | `booking_form` | schema-driven widget mapping |
| Register self/companions | reservations, reservation_participants | `companions`, booking | companion flag and cap |
| Submit form answers | reservation_answers, reservation_answer_files | `booking_form` | booking vs participant scope |
| Upload registration attachment | file_assets, reservation_answer_files | file upload field | MIME, size, ownership |
| Agency approve/reject/waitlist | reservations, reservation_status_history | agency reservation workflow | state transition, capacity lock |
| Traveler reservation history | reservations, participants | `reservations` | traveler only sees own |
| Traveler withdrawal/cancel | reservations, history, notifications | reservation detail | agency notification, cancellation rules |
| Waiting list | reservations.waitlisted_at/status | waitlist views | FIFO ordering |
| Trip announcements | trip_announcements | `announcements` | confirmed participant access |
| In-app notification inbox | notifications | `notifications` | unread/read state |
| FCM delivery | push_devices, notifications | push service | token lifecycle, retry |
| Traveler profile | traveler_profiles | `profile` | profile update validation |
| Language/theme setting | local SharedPreferences | app settings | persists locally, no API call |
| Offline trip details | local cached_trips | repository/cache | stale indicator, fallback |
| Offline own reservations | cached_reservations | repository/cache | user scoping, logout clearing |
| Offline announcements | cached_announcements | repository/cache | only previously authorized data |

## Out of MVP trace

Payments, refunds, QR check-in, memories, Pro subscriptions, itinerary generator, pricing calculator, advanced analytics, promotions, marketplace, automated verification/OCR, OAuth, local guides, destination catalog and international trips are intentionally not mapped to MVP tables/endpoints.
