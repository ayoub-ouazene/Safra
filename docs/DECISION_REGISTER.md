# Safra MVP Decision Register

Use these statuses: **Confirmed**, **Proposed**, **Pending**. Copilot must not silently turn a proposed/pending item into a product requirement.

| ID | Topic | Current decision | Status / action |
|---|---|---|---|
| D-01 | Mobile framework | Flutter, Android and iOS | Confirmed |
| D-02 | Backend | FastAPI | Confirmed direction |
| D-03 | Cloud database | PostgreSQL on Neon; accessed through FastAPI only | Confirmed |
| D-04 | Local DB | SQLite; Drift is recommended | Proposed implementation library |
| D-05 | Push notifications | Firebase Cloud Messaging | Confirmed direction |
| D-06 | MVP account types | Traveler and agency owner | Confirmed |
| D-07 | Authentication | Email and password; accept structurally valid addresses without ownership verification in MVP; no OAuth or SMS OTP | Confirmed; verification is post-MVP |
| D-08 | Password recovery | Not included in MVP; future delivery channel/provider remains undecided | Post-MVP |
| D-09 | Identity-document verification | No ID scanning/OCR in MVP | Confirmed future work |
| D-10 | Agency-document verification | No document upload/OCR or agency verification in MVP; new agencies default `unverified` and may publish. Future admin-dashboard verification is post-MVP | Confirmed |
| D-11 | Agency staff accounts | One agency owner account; no staff accounts | Confirmed |
| D-12 | Wilaya lookup | No remote wilaya table; use matching versioned Flutter/FastAPI JSON catalogs | Confirmed |
| D-13 | Wilaya count | Historical 58-wilaya catalog, with two-character codes, is the approved MVP catalog | Confirmed |
| D-13a | Wilaya catalog files | `mobile/assets/data/wilayas.json` and `backend/reference_data/wilayas.json` contain the same 58 entries; `catalogVersion` is `1.0.0` | Confirmed |
| D-14 | Trip route model | One departure and one destination; multi-day trip allowed; no route stops | Confirmed MVP scope |
| D-15 | Trip images | One cover and optional additional images | Confirmed |
| D-16 | Trip categories | Proposed starter catalog of `sahara`, `hiking`, `camping`, `cultural`, `beach`, `family`, `school`, and `others`; static versioned JSON, no Neon category table | Confirmed initial list; translations can follow |
| D-17 | Dynamic forms | Versioned custom registration form, typed fields, optional/required, per-booking or per-participant answers | Confirmed |
| D-18 | Companion booking | Only when agency permits; each agency configures the maximum participants per reservation | Confirmed |
| D-19 | Reservation decisions | Manual agency decisions; individual or bulk confirm, reject, or waitlist selected pending requests, whether or not trip is full | Confirmed |
| D-20 | Capacity rule | Trip capacity is total trip seats; confirmed groups hold their seats through cancellation review until approval; pending requests do not hold capacity; confirmation locks trip row and rechecks capacity | Confirmed |
| D-21 | Waitlist | Agency may waitlist or reject pending requests individually or in bulk; confirmed requests consume capacity; released seats are offered by individual notifications, agency selects/confirms manually | Confirmed |
| D-22 | Automatic waitlist offer timer | Not implemented in MVP; Figma mentions a six-hour offer window | Pending / default excluded |
| D-23 | Cancellation | Pending/waitlisted reservations cancel immediately by traveler; confirmed reservations enter `cancellation_requested`; agency must approve, with no rejection; final status is `cancelled_by_traveler`, releasing the seat | Confirmed |
| D-24 | Refunds | No in-app refunds; handled outside Safra between traveler and agency | Confirmed |
| D-25 | Payments | No trip payment functionality in MVP | Confirmed |
| D-26 | Offline | Read-only cached trip/reservation/authorized announcement data; account deletion clears private local cache | Confirmed
| D-27 | Offline writes | No offline booking/cancel/approval/announcement writes | Confirmed recommendation |
| D-28 | Language/theme preference | Local device storage; no cloud preferences table | Confirmed approach |
| D-29 | Profile home wilaya | Optional home Wilaya/city may be stored in traveler profile and cached locally | Confirmed |
| D-30 | Object storage | Cloudinary with FastAPI-signed uploads; Cloudinary secret remains backend-only | Confirmed |
| D-31 | File access | Public trip images; private reservation attachments with authorization-checked access/signed delivery | Confirmed |
| D-31a | File asset identity | Reuse `file_assets.object_key` as the Cloudinary public ID; no new schema column | Confirmed |
| D-31b | Push delivery | PostgreSQL notifications are authoritative; asynchronous FCM retries do not roll back in-app rows. FCM credentials must be configured when push implementation begins | Confirmed
| D-34a | Agency trust | No verification in MVP; new agencies remain unverified but can publish; future verification is independent admin-dashboard functionality | Confirmed |
| D-32 | Payments provider for future version | Chargily discussed, but multi-merchant agency collections not validated | Future/pending; no MVP schema |
| D-33 | Reviews | Not included in current MVP schema | Pending future product decision |
| D-34 | Admin/moderator | No admin app role or verification workflow in MVP; future agency verification will use an independent admin dashboard | Confirmed MVP exclusion |
| D-35 | Seller/marketplace | Excluded from MVP | Future work |
| D-36 | Premium features | No functional subscription or Pro feature in MVP; UI may show nonfunctional preview | Confirmed |
| D-37 | MVP exclusions | Preserve all approved exclusions: payments/refunds, marketplace/sellers, subscriptions, QR/check-in, memories, itinerary/pricing tools, advanced analytics, promotions, OAuth, OCR/document verification, local guides and international travel | Confirmed |
| D-38 | Same-day trips | A trip may start and end at the same timestamp/date; the end must not be earlier than the start, and the duration remains at least one day | Confirmed |

## Remaining implementation decisions

1. Confirm Cloudinary upload transformation and private attachment delivery details.
2. Confirm account-deletion behavior and retention periods before production launch.
3. Confirm final localized labels/translations for the agreed trip-category codes.

## Change-control rule

When a decision changes, update this register, `SAFRA_MASTER_CONTEXT.md`, the database/API docs if relevant, and the matching Copilot instructions/prompts. Record significant architectural changes as an ADR in `docs/adr/`.
