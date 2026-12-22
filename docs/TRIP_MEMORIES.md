# Trip memories setup

Safra stores a Google Drive folder link and an optional message for each finished trip. It does not store the photos. The agency can edit or remove the link. The first publication creates one Safra inbox/FCM notification per confirmed booking account, including accounts with a pending cancellation request. Check-in status is not used.

## Google Drive configuration

1. In the Safra Google Cloud project, enable the **Google Drive API**.
2. Create an API key restricted to the Google Drive API. Set it as `GOOGLE_DRIVE_API_KEY` in the backend environment and the Vercel backend project. Do not add it to the Flutter app.
3. Without this key, agencies can still share a folder and travelers can open it in an in-app browser. Access checks and the native photo grid return an unavailable state.
4. Agencies should share the folder as **Anyone with the link → Viewer** for frictionless access. Restricted folders are accepted with a warning; travelers must have Google access to see them. Link access can be forwarded outside Safra.

The photo grid uses Drive's public-folder file listing and short-lived thumbnail links. Opening a photo loads the original image through an authenticated Safra endpoint, with folder membership checked before streaming the bytes from Drive. Travelers can zoom and save it to their device gallery. The original is not stored by Safra; it is downloaded on demand and limited to 25 MB per image. **Open in Google Drive** remains available. Changes to a Drive folder appear when the traveler refreshes the memories page.

## Database and deployment

The hosted Neon database was upgraded from `20261222_0016` through `20261222_0018`. The preceding `0017` migration removes the old traveler ID-scan name columns; all 22 traveler profiles retained their `full_name`, and none had a scanned-name variant before removal. After the upgrade, `trip_memories` exists and Alembic reports `20261222_0018`.
