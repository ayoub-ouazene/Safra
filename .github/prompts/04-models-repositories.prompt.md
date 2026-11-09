# Prompt 04 — Traveler Models and Repository Contracts
 
Implement typed domain models and API DTOs for the traveler MVP based on `docs/DATABASE_ARCHITECTURE_MVP.md` and `docs/API_CONTRACT.md`.

At minimum cover: public trip summary/detail, agency public summary, trip media, dynamic form version/field, reservation, reservation participant, reservation answer, reservation status history, announcement and notification.

Define repository interfaces for authentication, trips/search, reservations, announcements, notifications and traveler profile. Implement fake/in-memory repositories with realistic sample data for UI development. Keep remote DTOs, domain models and UI state separated where useful. Do not hardcode the entire application into widgets. Add serialization and repository tests. Do not implement actual HTTP calls in this prompt.
