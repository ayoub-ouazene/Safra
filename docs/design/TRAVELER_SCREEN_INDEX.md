# Safra Traveler Screen Index

Canonical inspection index for the traveler MVP design. The Safra Figma file is the primary design reference; screenshots under `docs/design/traveler/` are secondary comparison references.

**Figma file:** [Safra](https://www.figma.com/design/7H9t9hVPgnDox6qWJSZ59Z/Safra?node-id=302-864&t=ZYqtzdb41LQIWkNQ-4)

## Mapping status

Only frame IDs directly verified during this audit are recorded. A frame is marked **UNMAPPED** when the individual Figma frame could not be identified with sufficient confidence. No frame ID is inferred from screenshot filenames or from the parent board.

| Screen | Figma frame | Dimensions | Screenshot | Purpose | Entry point | Outgoing navigation | Interactions and visible states |
|---|---|---:|---|---|---|---|---|
| Welcome / landing | UNMAPPED | UNMAPPED | UNMAPPED | Safra landing and domestic-trip positioning | App launch | Role selection, sign in | Traveler start and agency registration actions are described in the screen map; individual frame not verified |
| Role selection | UNMAPPED | UNMAPPED | UNMAPPED | Choose traveler or agency account type | Welcome | Traveler login/registration, agency registration | Account-type selection; individual frame not verified |
| Sign in | UNMAPPED | UNMAPPED | UNMAPPED | Authenticate with email or phone and password | Welcome or role selection | Explore, traveler registration, password recovery | Identifier, password, show/hide password, submit; individual frame not verified |
| Traveler registration | UNMAPPED | UNMAPPED | UNMAPPED | Create traveler account | Role selection or sign in | Explore or sign in | Full name, email, phone, password, consent; individual frame not verified |
| Password recovery | UNMAPPED | UNMAPPED | UNMAPPED | Start password recovery | Sign in | Reset flow or sign in | Email or phone recovery action; delivery details remain undecided |
| Explore / featured expeditions | `257:1014` (`Stage A · Featured expeditions`) | 390 x 944 | [explore page .png](traveler/explore%20page%20.png) | Browse featured published trips | Authenticated traveler shell, Explore | Search, trip details, Bookings, Alerts, Profile | Departure wilaya selector, Safra logo, search prompt, featured trip cards, price, agency identity, verification text and available places; loading, empty, error and offline states are not visibly specified in the inspected frame |
| Explore home header | `257:1021` (`Home header`) | 350 x 40 | [explore page .png](traveler/explore%20page%20.png) | Current departure context and branding | Explore | Wilaya selection | Departure selector and Safra logo |
| Explore search field | `257:1032` (`Expedition search`) | 350 x 48 | [explore page .png](traveler/explore%20page%20.png) | Start trip discovery | Explore | Search results | Search prompt and quick-search control |
| Featured trip card | `258:819` (`Trip Card · Featured`) | 350 x 256 | [explore page .png](traveler/explore%20page%20.png) | Present a featured trip | Explore | Trip details | Image area, title, agency, price in DZD and remaining-seat indicator |
| Search results | UNMAPPED | UNMAPPED | [search results.png](traveler/search%20results.png) | Display matching published trips | Explore search | Trip details, filters | Query, result count, sorting and result cards; exact individual frame not verified |
| Filter trips | UNMAPPED | UNMAPPED | [filter page.png](traveler/filter%20page.png) | Refine trip discovery | Search results | Search results | Departure, duration, category, price and availability/sort controls; exact individual frame not verified |
| Trip details | UNMAPPED | UNMAPPED | [Trip Details.png](traveler/Trip%20Details.png) | Show a published trip and agency summary | Explore or search results | Registration, announcements, back | Media, route, dates, duration, price, availability, services, schedule, instructions and agency contact; exact individual frame not verified |
| Dynamic trip registration | UNMAPPED | UNMAPPED | [Dynamic TRIP Registration Form.png](traveler/Dynamic%20TRIP%20Registration%20Form.png) | Collect answers for the immutable published form version | Trip details | Add companions or request submitted | Typed dynamic fields, validation, file input where requested; exact individual frame not verified |
| Add companions / participants | `286:2721` (`V3 · 10 Additional Participants`) | 390 x 844 | [adding many participants.png](traveler/adding%20many%20participants.png) | Register companions when the agency permits it | Registration | Registration, request submitted | Back control, Participants title, add-companions explanation, primary booker row and participant list; exact lower content was not fully mapped |
| Participants header | `286:2728` (`Frame`) | 350 x 44 | [adding many participants.png](traveler/adding%20many%20participants.png) | Navigate participant management | Add companions | Back or participant actions | Back label, centered Participants title and overflow/action affordance |
| Add companions section | `286:2735` (`Frame`) | 312 x 50 | [adding many participants.png](traveler/adding%20many%20participants.png) | Explain companion registration | Add companions | Add participant action | Add Companions heading and explanatory text |
| Request submitted | UNMAPPED | UNMAPPED | [Request Submitted.png](traveler/Request%20Submitted.png) | Confirm reservation request submission | Registration | Reservation detail, reservations, Explore | Submission confirmation and next-action guidance; exact individual frame not verified |
| My reservations | UNMAPPED | UNMAPPED | [My Reservations.png](traveler/My%20Reservations.png) | List the traveler's reservations | Traveler shell, Bookings | Reservation details, waitlist detail | Confirmed, pending, waiting-list and cancelled states; exact individual frame not verified |
| Reservation details | UNMAPPED | UNMAPPED | [Reservation Details.png](traveler/Reservation%20Details.png) | Show one owned reservation | My reservations or notification | Withdraw, waitlist, announcements | Reference, trip, participants, status, dates, agency and submitted timestamp; exact individual frame not verified |
| Withdraw reservation | UNMAPPED | UNMAPPED | UNMAPPED | Confirm traveler withdrawal | Reservation details | My reservations or reservation details | Optional withdrawal reason; no screenshot supplied and no individual frame verified |
| Waiting list status | UNMAPPED | UNMAPPED | [Waiting List Status.png](traveler/Waiting%20List%20Status.png) | Explain waitlist state and queue position | Reservation details or My reservations | Reservation details, My reservations | Queue position and explanation; no automatic six-hour offer timer is approved |
| Trip announcements | UNMAPPED | UNMAPPED | [trip annoucements.png](traveler/trip%20annoucements.png) | Read one-way agency announcements | Reservation details or notification | Reservation details, notifications | Confirmed participants only; no chat or participant identities |
| Notifications | UNMAPPED | UNMAPPED | [notifications page.png](traveler/notifications%20page.png) | Read PostgreSQL-backed in-app notifications | Traveler shell, Alerts | Related reservation, trip or announcement | Notification list, read state and related-item navigation |
| Traveler profile and settings | UNMAPPED | UNMAPPED | [profile and settings.png](traveler/profile%20and%20settings.png) | Manage traveler profile and local preferences | Traveler shell, Profile | Logout, back | Profile details, language and local theme/preferences; no cloud user-preferences table |

## Verified Figma hierarchy and visual evidence

### Explore board

- Parent inspected: `302:864`, the traveler design board.
- Verified screen frame: `257:1014`, `Stage A · Featured expeditions`.
- Screen size: 390 x 944.
- Header: `257:1021`, `Home header`, 350 x 40.
- Departure selection is nested in the header.
- Search: `257:1032`, `Expedition search`, 350 x 48.
- Featured card: `258:819`, `Trip Card · Featured`, 350 x 256.
- Bottom navigation: `257:1069`, 350 x 36.
- The inspected board uses a 20px horizontal screen margin for the 350px content width.
- The visible bottom destinations are Explore, Bookings, Alerts and Profile.

### Add companions board

- Verified screen frame: `286:2721`, `V3 · 10 Additional Participants`.
- Screen size: 390 x 844.
- Header frame: `286:2728`, 350 x 44.
- Add-companions content frame: `286:2735`, 312 x 50.
- The screen shows a primary booker and participant-management context.

## Screenshot comparison status

The screenshot files are present and linked above. Exact pixel-level comparison was not performed during this inspection because the individual Figma frame mapping is incomplete for most screens. No screenshot/Figma discrepancy is asserted where the frame is UNMAPPED.

## Missing mappings

The following screens still require direct individual-frame identification in Figma:

- Welcome / landing
- Role selection
- Sign in
- Traveler registration
- Password recovery
- Search results
- Filter trips
- Trip details
- Dynamic trip registration
- Request submitted
- My reservations
- Reservation details
- Withdraw reservation
- Waiting list status
- Trip announcements
- Notifications
- Traveler profile and settings

The next design audit should inspect the individual frames under the board rather than using the parent board alone, then replace each UNMAPPED entry only after verifying the frame name, node ID and dimensions.
