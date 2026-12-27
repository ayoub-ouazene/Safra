# Safra web showcase

This standalone site presents Safra, the Flutter app for organized travel within Algeria. An interactive phone concept lets visitors open sample trips and switch between Explore, Bookings, Alerts, and Profile. Two silent, chaptered tours show the [Flutter app](../mobile/lib/features/) running on an Android phone. The interface in the recordings is Arabic. The surrounding explanations and controls follow the website language.

## App demos

- `/#travelers` opens the 20-second trip selection, registration and ticket tour.
- `/#agencies` opens the 25-second trip creation, custom form, seat review, announcement and attendance tour.
- `/#request` and `/#updates` remain shortcuts to traveler registration and tickets.

The component in `components/app-preview.js` plays a self-hosted H.264 file from `public/demo/`. Each chapter is five seconds. Keep the ordered steps in `lib/demo-copy.js` aligned across English, French and Arabic. The MP4s have no audio track. They use portrait frames at 648 × 1286 and 30 fps, with matching WebP posters. The selected video can start buffering within 96 pixels of the viewport. Playback pauses offscreen and defaults to manual for reduced motion and data saving. For replacements, encode with FFmpeg `-movflags +faststart` so the MP4 index precedes the frames. Demo assets have a one-day browser cache and a seven-day shared cache. Use a new filename for changes that must appear immediately.

The hero uses a local Playfair Display italic font for the country name in English and French. The interactive phone uses localizable text and a decorative, non-scannable ticket illustration. Djanet and Bookings are sample screens based on the traveler demo. The separate videos retain the original Android interface.

The films combine device recordings with sample values, edited form fields, a simulated attendance result and a non-scannable ticket graphic. Check every replacement for visible names, phone numbers, real codes, notifications and account data before publishing. Keep raw recordings outside the website. The gallery and landscapes are generated illustrations.

## Preview

From the repository root, run:

```powershell
cd web
npm ci
npm run dev
```

Open [the local Safra site](http://localhost:3000/). The home page previews live trips, and `/trips` lists upcoming published trips with available places, search, sorting, and pagination. Trip details remain at `/trips/{trip-id}`. These pages fetch the backend's public trips API; the home page remains usable if the API is unavailable. Set `SAFRA_PUBLIC_API_URL` to an alternate API base URL for local testing; it defaults to the hosted Safra API. The language switcher supports English, French, and Arabic (RTL), remembers the choice in a cookie, and otherwise follows the browser's preferred language. Agency-authored trip text appears as entered in the backend.

To preview a share card without deploying, open `/trips/{trip-id}/opengraph-image` in the local site and inspect the page HTML for `og:title`, `og:description`, and `og:image`. Set `SAFRA_PUBLIC_SITE_URL=http://localhost:3000` when testing local metadata so its image URL points to your local server. A social platform's own link preview needs a publicly reachable HTTPS URL; a temporary HTTPS tunnel can expose the local Next server for that test. Use a future published trip ID.

## Guide, usage terms, and privacy information

`/guide` contains the traveler and agency guides, booking and ticket rules,
cancellations, memories, Pro payment behavior, usage terms, and a description of
stored data, service providers, permissions, retention, and privacy requests.
The shared footer links to the guide and its `#terms` and `#privacy` sections;
the main navbar remains unchanged. The app opens `/guide?lang=en`, `fr`, or `ar`
from both profile pages. The website language switcher also works on these links.

Maintain all three versions in `lib/guide-content.js` and update their displayed
revision dates when behavior or policy changes. Support and privacy requests go
to `safra.contactme@gmail.com`. Content describes the current implementation,
including Chargily **test mode** and retained records after administrative removal.
Review the terms and privacy wording with the responsible Safra operator before
publication; this page does not implement a consent workflow or certify legal
compliance. Update it before enabling real payments or changing retention,
providers, or how data is shared.

Deploy this website update before distributing the app with the new guide link.

The guide hero uses its own generated Mediterranean coastal illustration at
`public/assets/guide-coast.webp`; it is illustrative, not a photograph of a verified
location. Its traveler, agency, and privacy tabs link to existing guide chapters,
support keyboard navigation, and respect reduced-motion preferences. The Sahara
hero remains on the landing page; trip pages use agency covers or the mountain
fallback. Footer guide links share the brand row where space allows.

## Android releases

The home page, password recovery fallback, and shared trip pages offer the same direct APK downloads from [Safra Android Build 6](https://github.com/ayoub-ouazene/Safra/releases/tag/android-build-6).

| Download | Android ABI | Size |
| --- | --- | --- |
| [ARM64](https://github.com/ayoub-ouazene/Safra/releases/download/android-build-6/app-arm64-v8a-release.apk) (recommended) | `arm64-v8a` | 99.41 MiB |
| [ARM32](https://github.com/ayoub-ouazene/Safra/releases/download/android-build-6/app-armeabi-v7a-release.apk) | `armeabi-v7a` | 80.93 MiB |
| [x86-64](https://github.com/ayoub-ouazene/Safra/releases/download/android-build-6/app-x86_64-release.apk) | `x86_64` | 112.10 MiB |

For the next release, run `gh release list` and `gh release view <tag> --json assets` from the repository. Update `lib/android-apks.js` with the asset URLs and byte counts, and update the table and download tests. Keep ARM64 first so the legacy `/downloads/safra.apk` path returns a 307 redirect to the current recommended APK. The download links work as ordinary browser navigation, without a client-side availability probe.

Run `npm test` and `npm run build` from `web/`. Deploy the Next.js project root on Vercel. Public trip pages require server rendering. Serve `/.well-known/assetlinks.json` publicly as JSON so Android can verify Safra's trip links. The association lists the release certificate and both team debug certificates. A build signed with a different debug certificate needs its certificate added before it can claim the domain.

To test shared trip links, use a signed release build that includes the Android `/trips/` intent filter and matches the release certificate in `public/.well-known/assetlinks.json`. Once Android verifies the domain, tapping the HTTPS share URL can open Safra directly. The trip page's **Open this trip in Safra** button opens the app from the browser, and its download options let visitors choose their device's architecture.

## Project map

- `mobile/` is the Flutter application. Travelers browse and filter published trips, use agency-defined forms to request seats, and track reservations and announcements. Agencies publish expeditions, customize forms, review requests and waitlists, manage participants, and send announcements.
- The Flutter app supports English, French, and Arabic, with read-only access to previously synced trip details, personal reservations, and authorized announcements. It uses Riverpod, GoRouter, and Drift.
- `backend/` is the FastAPI service for accounts, trips, forms, reservations, uploads, and notifications. It owns authorization and seat allocation and connects to Neon PostgreSQL, Cloudinary, and Firebase Cloud Messaging.
- `database/` contains the reference schema, and `backend/alembic/` manages migrations. The [project context](../docs/SAFRA_MASTER_CONTEXT.md) describes the product and the [architecture guide](../docs/ARCHITECTURE.md) covers how the components fit together.

## Hero artwork

The landing hero uses two separately generated ImageGen landscapes. Desktop uses `public/assets/sahara-hero.webp` (1774 × 887) and mobile uses `public/assets/sahara-small.webp` (941 × 1672). The destination gallery uses the Constantine, Ghardaïa and El Ourit illustrations in `public/demo/`.

> Photorealistic natural travel editorial photograph for the full-bleed background of the Safra mobile app website. A wide cinematic panorama inspired by the Algerian Sahara near Djanet, especially the Erg Admer dunes at late golden hour. Layered wind-carved amber dunes, fine foreground ripples and a few distant dark Tassili sandstone mesas on the horizon. The most visually rich dunes sweep diagonally from lower center toward upper right, with the lit dune ridges and warm dusty backlight concentrated on the right. Darker quiet sandstone shadows on the left half for overlaying web typography. A narrow hazy sky above the low horizon, soft natural color and believable film texture. Extremely wide landscape composition. The scene is a landscape only: no phone, no people, no vehicles, no lettering, no marks, no UI, no graphics.

The phone concept also uses two built-in ImageGen photos. The `preview-mountain*.webp` and `preview-coast*.webp` assets include small trip thumbnails and higher-resolution screen covers.

> Two separate photorealistic travel photos in a clean 2-panel contact sheet with NO margins and NO text. Very wide horizontal format, split exactly in the middle with a hard straight seam. Left half: an Algerian Tell Atlas mountain hiking landscape, green oak and cedar forest across layered rugged hills, a sunlit rocky walking trail in foreground, blue mountain ridges far away, natural daylight, editorial travel photography. Right half: an Algerian Mediterranean coastal landscape inspired by the rocky green hills of the Jijel coast, turquoise water on a small rocky cove, windswept Mediterranean vegetation, no buildings, natural daylight, editorial travel photography. Make each half an independent centered landscape composition with the main subject near its own center so each can be cropped into a small mobile trip listing thumbnail. Realistic detail and muted rich colors. No people, no flags, no logos, no lettering, no watermark.
