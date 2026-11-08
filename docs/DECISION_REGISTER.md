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
| D-07 | Authentication | Email and/or phone with password; no OAuth in MVP | Core scope confirmed; exact OTP/email verification delivery pending |
| D-08 | Password recovery | Figma includes recovery screen | Include only after delivery channel and abuse protection are decided |
| D-09 | Identity-document verification | No ID scanning/OCR in MVP | Confirmed future work |
| D-10 | Agency-document verification | No document upload/OCR in MVP; new agencies default `unverified`; manual status change to verified; unverified agencies may publish | Confirmed |
| D-11 | Agency staff accounts | One agency owner account; no staff accounts | Confirmed |
| D-12 | Wilaya lookup | No remote wilaya table; use matching versioned Flutter/FastAPI JSON catalogs | Confirmed |
| D-13 | Wilaya count | Historical 58-wilaya catalog, with two-character codes, is the approved MVP catalog | Confirmed |
| D-13a | Wilaya catalog files | `mobile/assets/data/wilayas.json` and `backend/reference_data/wilayas.json` contain the same 58 entries; `catalogVersion` is `1.0.0` | Confirmed |
| D-14 | Trip route model | One departure and one destination; multi-day trip allowed; no route stops | Confirmed MVP scope |
| D-15 | Trip images | One cover and optional additional images | Confirmed |
| D-16 | Trip categories | Static controlled codes/catalog in assets and backend; no Neon category table | Proposed; finalize category list |
| D-17 | Dynamic forms | Versioned custom registration form, typed fields, optional/required, per-booking or per-participant answers | Confirmed |
| D-18 | Companion booking | Only when agency permits; configurable max participant count | Confirmed; decide default max and cap |
| D-19 | Reservation decisions | Manual agency approval/rejection/waitlist | Confirmed |
| D-20 | Capacity rule | Only confirmed reservations consume seats; pending does not hold capacity; approval locks trip row and checks again | Proposed; confirm with product owner |
| D-21 | Waitlist | FIFO by waitlisted_at then reservation ID | Proposed |
| D-22 | Automatic waitlist offer timer | Not implemented in MVP; Figma mentions a six-hour offer window | Pending / default excluded |
| D-23 | Cancellation | Traveler can withdraw/cancel; agency receives notification | Confirmed capability; whether confirmed reservations cancel immediately or require agency action pending |
| D-24 | Refunds | No in-app refunds; handled outside Safra between traveler and agency | Confirmed |
| D-25 | Payments | No trip payment functionality in MVP | Confirmed |
| D-26 | Offline | Read-only cached trip/reservation/authorized announcement data | Confirmed scope; cache retention and encryption to finalize |
| D-27 | Offline writes | No offline booking/cancel/approval/announcement writes | Confirmed recommendation |
| D-28 | Language/theme preference | Local device storage; no cloud preferences table | Confirmed approach |
| D-29 | Profile home wilaya | Store on traveler profile in cloud if used as cross-device profile data; cache locally | Proposed; decide if profile field is needed |
| D-30 | Object storage | Cloudinary with FastAPI-signed uploads; Cloudinary secret remains backend-only | Confirmed |
| D-31 | File access | Public trip images; private reservation attachments with authorization-checked access/signed delivery | Confirmed |
| D-31a | File asset identity | Reuse `file_assets.object_key` as the Cloudinary public ID; no new schema column | Confirmed |
| D-31b | Push delivery | PostgreSQL notifications are authoritative; an asynchronous FCM worker retries, cleans invalid tokens, and never rolls back in-app rows on push failure | Confirmed |
| D-34a | Agency trust | Manual verification remains; no paid verification/trust badge system | Confirmed |
| D-32 | Payments provider for future version | Chargily discussed, but multi-merchant agency collections not validated | Future/pending; no MVP schema |
| D-33 | Reviews | Not included in current MVP schema | Pending future product decision |
| D-34 | Admin/moderator | No admin/moderator app role required for traveler MVP; internal agency verification may be handled manually | Confirm MVP scope; future admin design pending |
| D-35 | Seller/marketplace | Excluded from MVP | Future work |
| D-36 | Premium features | No functional subscription or Pro feature in MVP; UI may show nonfunctional preview | Confirmed |
| D-37 | MVP exclusions | Preserve all approved exclusions: payments/refunds, marketplace/sellers, subscriptions, QR/check-in, memories, itinerary/pricing tools, advanced analytics, promotions, OAuth, OCR/document verification, local guides and international travel | Confirmed |

## Required decisions before production

1. Confirm authentication verification and password-reset delivery provider.
2. Confirm Cloudinary upload transformation/size policy and private attachment delivery details.
4. Confirm confirmed-reservation cancellation semantics.
5. Confirm whether pending requests can be placed on a waitlist before the trip becomes full.
6. Confirm the companion booking cap and default behavior.
7. Decide whether the Figma six-hour waiting-list seat offer is deferred.
8. Decide whether home wilaya is a server profile field or purely local discovery preference.

## Change-control rule

When a decision changes, update this register, `SAFRA_MASTER_CONTEXT.md`, the database/API docs if relevant, and the matching Copilot instructions/prompts. Record significant architectural changes as an ADR in `docs/adr/`.
