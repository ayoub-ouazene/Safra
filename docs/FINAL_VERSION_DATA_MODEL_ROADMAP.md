# Safra Final-Version Data Model Roadmap (Not an MVP Schema)

This file records future data domains so the team can avoid painting the MVP into a corner. **Do not create these tables during MVP development.** Revisit each domain after the MVP is stable and its behavior is approved.

| Future domain | Likely entities/tables when designed | Why excluded now |
|---|---|---|
| Payments and agency merchant connections | merchant_connections, payment_intents, payment_transactions, payment_events, refunds if product/legal flow requires | No trip payments in MVP; provider multi-merchant model is unresolved |
| Agency subscriptions | subscription_plans, agency_subscriptions, invoices/renewals, entitlement history | Pro features are nonfunctional in MVP |
| Marketplace | seller_profiles, products, product_media, listing_subscriptions, orders only if order/fulfillment process is decided | Marketplace launch is after year one and buying/delivery process not finalized |
| QR tickets and attendance | tickets, ticket_participants, check_in_events | QR ticketing/check-in excluded from MVP |
| Trip memories | trip_memory_links, external_album_permissions or integration records | Google Drive sharing excluded from MVP |
| Itinerary generator | itinerary_drafts, itinerary_days, itinerary_items, place references, generation metadata | Generator and interactive maps excluded from MVP |
| Cost/pricing calculator | trip_cost_scenarios, cost_items, pricing_scenarios, assumptions | Deterministic calculator excluded from MVP |
| Advanced analytics | analytics events/facts or derived materialized views | No advanced analytics in MVP; do not prematurely log every event |
| Promotions | campaigns, placements, audience rules, campaign impressions | Sponsored placements and campaigns excluded from MVP |
| Advanced verification | verification_cases, verification_documents, verification_checks, audit records | No document scan/OCR in MVP; current state is a manual flag |
| Local guides | guide_profiles, guide_services, availability, bookings/reviews if approved | Future vision only |
| Destination catalogue | destinations, attractions, localized content, coordinates, opening/visit details | Future independent-traveler guide |
| International travel | country/region references, international trip specifics, additional compliance fields | MVP is domestic Algeria only |
| Reviews | reviews, ratings, moderation decisions | User has not reconfirmed reviews for the current MVP |
| Advanced role permissions | roles, permissions, user-role assignments, staff memberships | MVP has traveler and one agency-owner account; no staff accounts |

## Extension principles

- Add a new domain only after product behavior, ownership, lifecycle and privacy requirements are defined.
- Prefer additive Alembic migrations; do not overload MVP columns with unrelated JSON blobs as a substitute for a future relational model.
- Design external payment and marketplace flows only after the provider and legal settlement model are confirmed.
- Keep backward compatibility for old reservations and their form versions.
- Do not introduce generic `user_preferences`, `wilayas`, or `trip_categories` cloud tables without a demonstrated multi-user server-side need.
