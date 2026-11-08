# Safra Traveler MVP — Screen Map from the Design PDF

Source: the user-provided `Safra Design.pdf`, one-page board. The screen labels and visual groups below are extracted from the traveler/auth portion of that board. Treat the PDF as the design source, not as a source for unspecified backend business rules.

## Authentication group

- Welcome / landing: Safra brand and domestic-trip positioning; buttons for traveler start and agency registration.
- Account type: Traveler / Agency.
- Sign in: email or phone, password, show/hide, forgot password, signup link.
- Traveler signup: full name, email, phone, password, consent/terms checkbox.
- Password recovery: email or phone and recovery action. Delivery provider and exact OTP/reset flow pending.
- Agency registration: included in shared app; typed agency name, contact, wilaya/city, optional tourism-license reference text field if team chooses. No scanned document upload or OCR in MVP.

## Traveler bottom navigation shown in design

- Explore
- Bookings
- Alerts
- Profile

Use a single root shell for these sections after authentication.

## Traveler Explore and discovery

- Departure wilaya selector (example in PDF: `16 - Algiers`).
- Search trips/cities.
- Category shortcuts/chips.
- Featured expedition/featured trip area.
- Trip cards with destination, departure, duration, agency, price in DZD, remaining places and detail action.
- Search Results with result count and sort.
- Filter Trips: departure wilaya, duration, trip category, price range, earliest departure date, remaining places/sort.

## Trip detail and reservation

- Trip details: image, agency identity and verification status, departure/destination, dates/duration, price, availability, included services, textual trip schedule, instructions, contact information.
- Add companions screen if agency allows multiple participants.
- Dynamic registration form: agency instructions, primary booker information, companion information, emergency contact and any fields configured for this trip. File upload input supported when the agency's form requests it.
- Review and submit reservation request. No payment checkout in MVP.

## Booking status and traveler records

- My Reservations with confirmed, pending, waiting-list and canceled categories/states.
- Reservation details: reference, trip, number of participants, status, departure details, agency information and submitted timestamp.
- Withdraw reservation confirmation screen with optional reason.
- Waiting-list detail with queue position and explanation. Figma mentions a 6-hour offer window; that timer is not approved for MVP and should not be implemented unless added to the decision register.

## Trip communication

- Trip announcements: one-way agency broadcast feed; no chat composer and no participant identities.
- Notifications: reservation request/status, trip announcement, departure/meeting-point changes, cancellation, waiting-list updates.
- Alerts tab in bottom navigation.

## Traveler profile

- Basic profile information.
- Language preferences: English, French, Arabic.
- Logout.
- Theme and other preferences remain local settings.

## Offline states

- Offline explanation / connection state.
- Previously cached trip details.
- Current user's own reservation details.
- Previously authorized trip announcements.
- Read-only. No offline submission/cancellation.

## Do not implement as functional MVP screens

Payment methods/checkout, payment success/failure, agency Chargily connection/payment overview, QR ticket/scanner, attendance, shared trip memories, Safra Pro purchase, itinerary generator, cost calculator, analytics, promotion, marketplace, and agency-document verification. Some exist in the post-MVP portion of the design PDF, but they are not MVP features.
