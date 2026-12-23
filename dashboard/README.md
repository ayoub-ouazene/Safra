# Safra Control

Private Next.js operations dashboard, separate from the public `web` site. It reads Safra's existing backend and does not need a database migration.

## Configure locally

1. Run `npm install` in this folder.
2. Run `powershell -ExecutionPolicy Bypass -File scripts/setup-local.ps1` and enter your admin email and a strong password when prompted. The password is hidden while typed. The script creates ignored `dashboard/.env.local` and adds a matching admin API key to the existing `backend/.env`.
3. Restart the backend, then run `npm run dev` here. Open `http://localhost:3001`.

For manual setup, copy `.env.example` to `.env.local`, use separate random values for the API key and session secret, put the API key in `backend/.env` too, and store a bcrypt password hash in `DASHBOARD_ADMIN_PASSWORD_HASH`. Escape each `$` in the hash as `\$` in `.env.local`, because Next.js expands unescaped dollar signs. In Vercel's environment variable settings, enter the plain hash without backslashes. Do not commit the password, hash, API key, or session secret.

Generate a strong secret in PowerShell with `[Convert]::ToHexString([Security.Cryptography.RandomNumberGenerator]::GetBytes(32))`. Generate the API key and session secret separately.

## Deploy

Create a **separate Vercel project** with Root Directory `dashboard`. Configure the dashboard environment variables there. Add `ADMIN_DASHBOARD_API_KEY` with the same value to the existing backend Vercel project. Apply the backend migrations through `20261223_0020` before deploying the new backend and dashboard. Keep the dashboard on its own private URL. The API key is used only in server code; the browser receives an HttpOnly, SameSite cookie after login.

The dashboard currently supports one administrator configured through environment variables. Use a unique strong password; rotate it by changing the bcrypt hash and session secret. A future team account system can replace this bootstrap login when separate administrator identities and audit attribution are needed.

## Included views

- Overview: account, agency, trip, reservation, and 30-day growth counts.
- Agency reviews: submitted documents, review history, approval and rejection with notes.
- Accounts and trips: searchable, read-only listings.
- Reports: verification, Pro, publishing, and recent growth metrics.
- Moderation: suspend and reactivate accounts, or remove accounts, trips, and agencies. Removal keeps database records for audit and hides the entity from the app. Removing an agency also removes its trips and blocks its owner. Active trip bookers receive a notification when their trip is removed.

Document links are short-lived signed links requested from the backend after admin authentication. Review actions are accepted only for a pending submission. The public website and mobile app authentication are unchanged.
