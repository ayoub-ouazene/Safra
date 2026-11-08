# ADR 0001: Keep stable reference catalogs out of Neon

- Status: Accepted for MVP (historical 58-wilaya catalog confirmed)
- Date: 2026-11-08

## Context

Wilayas and trip categories are controlled reference values, rarely changed by normal users, and needed for offline filters and forms. The product owner prefers not to make mobile clients fetch them from the cloud database.

## Decision

- Bundle versioned JSON catalogs in Flutter assets.
- Keep a matching catalog/constants file on the FastAPI backend for validation.
- Store only the selected two-character wilaya code (and category code) in business rows such as traveler profile and trip.
- Do not create Neon `wilayas` or `trip_categories` tables for MVP.
- Keep a catalog version and verify client/backend compatibility where needed.

## Consequences

- Dropdowns and filters work offline and require no reference-table API request.
- Client and server catalogs must be kept in sync through release/review discipline.
- The number of wilayas is not a schema constant. The selected catalogue can change without adding lookup tables.
- MVP ships the historical 58-wilaya list shown in current designs. Flutter and FastAPI must use matching versioned JSON catalogs with exactly 58 two-character-coded entries.
