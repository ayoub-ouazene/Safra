# Prompt 10 — Companion Management and Reservation Submission

Implement the companion step and reservation submission UI using the trip policy returned by API: `allow_companions` and `max_participants_per_reservation`.

Allow the traveler to register self and additional participants only if the trip permits. Validate participant count and show remaining allowed slots. The primary traveler must be identified. Collect participant-scope form answers for each participant and booking-scope answers once.

Submit through the reservation repository with a generated idempotency key. On success navigate to the submitted/pending confirmation state. MVP has no online payment, deposit, refund, checkout or payment status. Do not simulate payment. Add tests for no-companion trips, companion cap, primary participant and retry/idempotency UX.
