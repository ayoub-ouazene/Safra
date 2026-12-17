# SAFRA-20 Implementation Report

## Executive summary

Drafts now open **Prepare Expedition** with direct access to the cover image editor, registration form builder, trip logistics, and read-only public listing preview. Each progress row links to the corresponding editor or preview. After the server confirms publication, the same expedition route displays **Manage Expedition**, with real occupancy and separate participant and expedition sections. The merged SAFRA-22 price parser and both regression files were preserved byte for byte. [SAFRA-20](https://ensia-team-x1w3fwoq.atlassian.net/browse/SAFRA-20)

The implementation is on `feature/s2-expedition-management`, based on `4ecae4c` from the synchronized `main` branch.

## Previous workflow and new navigation

Previously, creating a draft opened the same Manage Expedition screen used for published trips. Both statuses showed the full action list and a summary with hardcoded zero occupancy. The public preview action opened the cover-image editor. The creation header showed a sequential step count.

| Action | Updated flow |
| --- | --- |
| Select New Expedition | Open the existing creation form with its required fields, date validation, and inclusive duration calculation. The header reads **New Expedition**. |
| Create a valid draft | POST once and open **Prepare Expedition** for the returned trip ID. |
| Open a saved draft or published trip | Open the existing `/agency/trips/:tripId` route. The persisted status selects Prepare Expedition or Manage Expedition. |
| Upload or replace a draft cover | Open the same media editor from Cover Image or its progress row. A successful upload returns to preparation for the same trip and refreshes cover readiness. |
| Edit draft logistics | PATCH the same expedition. A successful save returns to preparation. A deep-linked editor also returns to the canonical expedition route. |
| Configure the registration form | Save an editable version or publish it using the existing builder. Back returns to the owning expedition. |
| Preview the listing | Open the agency preview route. Back returns to the same preparation or management screen. |
| Publish the expedition | Keep preparation visible while the request is pending. The server-confirmed response switches the existing screen to Manage Expedition. A failed request leaves preparation visible with an error. |

## Draft preparation and publication

The draft summary shows the title, status, departure and destination, saved dates and inclusive duration, capacity, and DZD price. **Prepare your expedition** always presents four actions in this order.

1. **Cover Image** — Upload or change your expedition image.
2. **Registration Form Builder** — Configure traveler questions.
3. **Trip Logistics & Inclusions** — Review or modify expedition details.
4. **Preview public listing** — See what travelers will see.

The draft Cover Image action opens the existing `AgencyMediaPage` and uses its image picker, validation, one-image preview, upload progress, and error handling. The repository continues to send replacements through `uploadTripImage` with the saved cover ID and invalidates the cover cache on success. A failed replacement keeps the persisted cover and leaves the selected replacement available for retry. Removing the selection reveals the saved image. Draft logistics focus on the existing trip fields and included and excluded services. Published logistics continue to provide cover management.

The progress card shows Trip information, Cover image, Registration form, and Preview public listing in that order. Completed and incomplete rows are clickable and use the same navigation handlers as the action list. Directional chevrons identify the shortcuts. A valid cover comes from the existing owner-scoped cover endpoint. Registration readiness reflects whether the trip has a current published form, including when an agency is editing a newer form draft. An empty form placeholder or an unpublished first draft leaves the form requirement incomplete. Opening the preview marks it reviewed for the current screen session. Preview remains optional.

The publish button is unavailable while readiness loads, when a requirement is missing, and while offline or publishing. Readiness errors offer a retry. The server checks ownership, draft status, the published form, and an active public cover on every publication request. A server rejection can refresh the displayed requirements.

## Published and historical management

**Participant management** provides request review, the confirmed participant roster, and the waiting list. **Expedition management** provides announcements, logistics, the versioned registration form builder, and the listing preview. Published logistics display saved details and retain the existing cover management path. The trip detail PATCH remains restricted to drafts.

The summary uses the stored duration and the existing reservation data. Occupancy counts confirmed seats and seats with a pending cancellation, matching the backend’s occupied-seat definition. The Cancel trip action sits below the management sections and retains its confirmation dialog.

Cancelled, completed, and archived trips show their status and saved details. A previously published trip retains its historical roster. Publication, participant decisions, announcements, form changes, and cover changes are unavailable for terminal trips through the workflow. Existing reservation records are preserved.

## Draft persistence and unsaved changes

Drafts keep the original backend ID and appear in My Expeditions after reopening the app. **Save & exit** returns from the saved preparation screen to the list. The trip editor, form builder, question editor, and cover picker guard unsaved input on their back paths. Trip and form editors also guard bottom navigation. The dialog offers Save changes, Discard changes, and Continue editing. Saving in the question editor applies the question to the form builder, whose save persists the form. A failed save leaves the editor and its input in place. Success feedback follows persistence.

The form builder continues to use expected revisions and immutable published versions. Saving a form draft and publishing it remain separate operations, and an existing published form stays current until the agency publishes a replacement.

## Riverpod, cache, and API compatibility

- The shared expedition screen reads the existing trip, form, cover, and reservation providers. The draft preview builds its listing from owner-scoped data and reuses the traveler detail presentation without rendering a reservation action.
- Successful trip publication or cancellation displays the server response immediately, invalidates the agency trip list and detail providers, and refreshes public trip providers. Existing repository invalidation clears the relevant saved collections. Form saves and cover uploads refresh their own collections.
- Offline preparation reads from the existing Drift cache. It can show a saved draft and its saved requirements. Publication stays disabled offline, and mutations continue to require the existing online API path.
- The agency registration-form GET, draft-save, and publish responses add `has_published_version`. The field addresses the case where the editable draft response alone cannot show whether a prior published version is still current. The public registration-form response keeps its existing shape.
- Publication and cancellation acquire the trip row lock before checking state. The server rejects reservation decisions on trips outside published status and rejects form and cover mutations on terminal trips. Owner checks, draft visibility rules, public reservation eligibility, and published logistics restrictions continue to use the existing services. Database schema changes were unnecessary.

[Trip service](../backend/app/modules/trips/service.py) · [Form service](../backend/app/modules/forms/service.py) · [Reservation service](../backend/app/modules/reservations/service.py) · [Media service](../backend/app/modules/files/service.py)

## Localization and visual references

The new titles, status messages, sections, readiness indicators, and unsaved-changes dialog are available in English, French, and Arabic. ARB resources and generated bindings were updated. The Agency app bar, bottom navigation, card styles, and theme are reused, and action chevrons follow reading direction. Tests at 390 pixels check that Publish trip and Save & exit can scroll above the bottom bar in all three languages. The expedition list card constrains its date and price labels so localized text can wrap after Save & exit.

The brief referenced screenshots of the prior workflow. The supplied attachment and linked issue contained the written brief and Jira summary, so the existing Flutter screens served as the visual reference.

| Draft preparation | Published management |
| --- | --- |
| ![Prepare Expedition rendered with a saved draft and missing publication requirements](safra-20/prepare-expedition.png) | ![Manage Expedition rendered with participant and expedition sections](safra-20/manage-expedition.png) |

These screenshots were rendered by Flutter using mocked trip data.

## Automated verification

| Check | Result |
| --- | --- |
| `flutter pub get` | Passed. The dependency lockfile has no diff. |
| `flutter gen-l10n` | Passed and regenerated the three locale bindings. |
| Focused expedition and media widget tests | **16 passed**, including the dedicated cover path, replacement retry, progress navigation, and compact layouts. |
| `flutter test` | **228 passed**, including 14 expedition lifecycle widget tests and all 58 SAFRA-22 regressions. |
| `flutter analyze` | **110 informational diagnostics**, with zero analyzer warnings or errors. This matches the analyzer result before the final refinement. |
| Backend unit suite | **102 passed** during the SAFRA-20 implementation, with five existing deprecation warnings. The final refinement uses the same backend code and endpoints. |
| `ruff check backend --statistics` | The SAFRA-20 implementation reported 215 findings, down from 222 at its baseline. |
| `git diff --check` | Passed. |

## Acceptance criteria

| Area | Verification |
| --- | --- |
| Draft creation and preparation | Widget coverage verifies that an invalid initial form creates nothing, a valid draft opens preparation, the four actions appear in the prescribed order, the summary has no occupancy, and missing requirements disable publication. |
| Progress shortcuts and cover editing | Widget coverage opens all four destinations from the progress card and returns to the same draft. A mocked upload through the dedicated action verifies the multipart request and readiness refresh. A mocked failed replacement verifies the original cover ID and single-image preview, followed by a successful retry. |
| Readiness and failures | Widget coverage verifies loading, a failed readiness request, retry, and readiness after publishing a form. Backend coverage verifies that a current published form still counts when a newer draft exists. |
| Preview | Widget coverage verifies that the draft preview displays its saved listing, excludes traveler reservation controls, and returns to preparation. Publication succeeds with the preview step still optional. |
| Draft persistence and navigation | Widget coverage verifies the original trip ID, a PATCH for logistics, draft retrieval from a fresh provider scope, and the absence of a duplicate POST. |
| Unsaved edits | Widget coverage verifies continue editing, Save changes, retained edits on failure, the question editor’s exit prompt, and the form builder’s system back prompt. Cover selection uses the same confirmation dialog. |
| Publication | Widget coverage holds the mocked HTTP response open, taps twice, and verifies one request. The published response switches the screen before a stale list refresh can show it as draft. Failed publication leaves the draft visible and checks the requirements again. |
| Published management | Widget coverage verifies both sections, seven management actions, actual counts, read-only published logistics, and confirmed cancellation. The backend suite covers the existing participant, waiting-list, announcement, form, cover, and public access flows. |
| Historical status and existing reservations | Tests verify that cancellation keeps the reservation record and blocks a subsequent decision, terminal forms remain readable, and the stored cover remains accessible after a rejected replacement. |
| Offline, localization, and SAFRA-22 | The Arabic phone-width UI test loads draft data through Drift with zero network requests and disables publication. The full suite exercises localization and Traveler regressions and passes the unchanged decimal price tests. |

## Manual Android verification

Use a disposable local API and database, a test agency account, and an isolated test image configuration. Start the local API on port 8000. On a USB-connected Android phone with debugging enabled, run these commands from `mobile`.

```powershell
adb reverse tcp:8000 tcp:8000
flutter run --dart-define=SAFRA_API_URL=http://127.0.0.1:8000/api/v1
```

1. Create a draft in French with `1500,50`. Verify that preparation opens, the API stores `1500.50` DZD, and publication is unavailable while a cover or published form is missing.
2. Open **Cover Image** directly. Pick, upload, and replace an image. Check that the screen returns to the same draft after upload and that the cover requirement updates. With a controlled upload failure, verify that removing the replacement selection reveals the existing saved cover.
3. Use each progress shortcut. Review logistics and check its unsaved-changes options. Save and publish the form, then verify that publication is available with preview still optional. Use Save & exit, restart the app, and reopen the same draft from My Expeditions.
4. Publish one test expedition with no preview visit. Verify that Manage Expedition appears, the management rows open their respective screens, and the cancellation dialog offers a way to keep the trip.
5. Repeat at phone width in English, French, and Arabic. In Arabic, check that chevrons follow reading direction. Scroll Publish trip and Save & exit into view and verify that both clear the bottom navigation. After loading a test draft online, go offline, reopen it from saved data, and check that publication is unavailable.

## Limits

The preview review marker is local to the open screen and can reset on reopening. The requester reviewed the earlier SAFRA-20 flow on a physical Android device. Physical-device verification of these refinements and live PostgreSQL and Cloudinary verification remain pending. The backend suite used isolated SQLite fixtures, and the screenshots used mocked application data.

## Files and Git status

The full SAFRA-20 implementation changes 25 existing files and adds six source or test files. The code diff totals **3,437 insertions and 687 deletions** when the new source and test files are included. This report and its two screenshots bring the total to nine new files. All changes are local and unstaged on `feature/s2-expedition-management`.

| Files | Change |
| --- | --- |
| [app_router.dart](../mobile/lib/app/app_router.dart) | Register the agency listing preview, key the management page by expedition ID, and give the existing media route its preparation return behavior. |
| [agency_models.dart](../mobile/lib/features/agency/agency_models.dart) | Read agency form readiness and count occupied reservation seats. |
| [agency_design.dart](../mobile/lib/features/agency/presentation/agency_design.dart) | Guard agency editor navigation and mirror action chevrons in RTL. |
| [agency_forms.dart](../mobile/lib/features/agency/presentation/agency_forms.dart) | Track edits and save results, include service fields, and preserve the SAFRA-22 price path. |
| [agency_pages.dart](../mobile/lib/features/agency/presentation/agency_pages.dart) | Connect the existing logistics, form, and cover editors to the status-aware flow. |
| [agency_widgets.dart](../mobile/lib/features/agency/presentation/agency_widgets.dart) | Keep expedition list metadata within compact viewports after Save & exit. |
| [agency_editor_exit.dart](../mobile/lib/features/agency/presentation/agency_editor_exit.dart) | New. Shared editor exit dialog and back navigation. |
| [agency_expedition_page.dart](../mobile/lib/features/agency/presentation/agency_expedition_page.dart) | New. Draft preparation, readiness, publication, management sections, and status-dependent summary. |
| [agency_expedition_preview.dart](../mobile/lib/features/agency/presentation/agency_expedition_preview.dart) | New. Read-only agency views for listing preview and restricted logistics. |
| [trip_details_page.dart](../mobile/lib/features/trip_details/trip_details_page.dart), [trip_listing_sections.dart](../mobile/lib/features/trip_details/trip_listing_sections.dart) | Extract shared display-only listing sections into a new file. Traveler booking controls remain in the Traveler page. |
| [app_en.arb](../mobile/lib/l10n/app_en.arb), [app_fr.arb](../mobile/lib/l10n/app_fr.arb), [app_ar.arb](../mobile/lib/l10n/app_ar.arb), [translation_lookup.dart](../mobile/lib/l10n/translation_lookup.dart) | Add translated expedition strings and title mappings. |
| [app_localizations.dart](../mobile/lib/l10n/app_localizations.dart), [app_localizations_en.dart](../mobile/lib/l10n/app_localizations_en.dart), [app_localizations_fr.dart](../mobile/lib/l10n/app_localizations_fr.dart), [app_localizations_ar.dart](../mobile/lib/l10n/app_localizations_ar.dart) | Regenerate localization bindings. |
| [forms/router.py](../backend/app/modules/forms/router.py), [forms/schemas.py](../backend/app/modules/forms/schemas.py), [forms/service.py](../backend/app/modules/forms/service.py) | Add the agency readiness field and enforce form permissions by trip status. |
| [trips/service.py](../backend/app/modules/trips/service.py), [reservations/service.py](../backend/app/modules/reservations/service.py), [files/service.py](../backend/app/modules/files/service.py) | Enforce publication, cancellation, reservation, and cover lifecycle rules. |
| [agency_expedition_lifecycle_test.dart](../mobile/test/features/agency/agency_expedition_lifecycle_test.dart) | New. Widget coverage for the expedition lifecycle. |
| [cancellation_media_test.dart](../mobile/test/features/agency/cancellation_media_test.dart), [test_cover_picker.dart](../mobile/test/support/test_cover_picker.dart) | Share the image picker fixture across media and lifecycle tests. |
| [test_agency_reservations_api.py](../backend/tests/unit/test_agency_reservations_api.py), [test_direct_image_upload.py](../backend/tests/unit/test_direct_image_upload.py), [test_forms_api.py](../backend/tests/unit/test_forms_api.py) | Cover cancelled decisions and cover changes, historical forms, and publication readiness across form versions. |
