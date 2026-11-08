# Prompt 11 — My Reservations, Detail and Withdrawal

Implement traveler reservation list and details from `docs/design_traveler.png` / Safra Design PDF.

Show the traveler's own requests grouped or filtered by status: pending review, confirmed, rejected, waitlisted, cancelled. Display reference code, trip summary, number of participants, submission/review dates and clear status text. Detail view shows participant details only to the booker, trip information, agency contact and status history that the API authorizes.

Implement withdrawal/cancellation confirmation UI and optional reason. Call the API online; never apply local optimistic status change before server success. Backend policy for canceling confirmed reservations is pending; keep the repository response in control and do not assume refund handling. No refund screen/payment wording. Add tests for state display and API failure.
