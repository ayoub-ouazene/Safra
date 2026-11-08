# Prompt 12 — Waiting List, Trip Announcements and Notifications

Implement the traveler waitlist detail, one-way trip announcement feed, and notifications inbox.

Waitlist display shows reservation status and position only if API returns it. Do not implement automatic six-hour seat offer countdown unless the decision register changes. Announcements are read-only broadcasts by the agency; do not add chat or participant list. API authorization controls which announcements appear. Notification types include request submitted/approved/rejected, traveler cancellation update, trip announcement, trip schedule/location change and trip cancellation.

Implement mark-as-read, notification deep links and refresh. FCM payload only prompts a data refresh; fetch authorized full data from API. PostgreSQL notification rows are authoritative; an asynchronous FCM worker retries delivery and removes invalid tokens using existing fields only. Push failures never roll back in-app notification rows. Add offline cache states for announcements and widget/repository tests.
