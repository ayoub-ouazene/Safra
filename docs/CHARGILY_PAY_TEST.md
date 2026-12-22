# Chargily Pay test integration

Safra uses Chargily Pay v2 **Test Mode** hosted checkout for agency Pro. Chargily processes a one-time card payment; Safra grants one calendar month or year after a verified `checkout.paid` event. Renewing before expiry extends the existing period. This does not enable any Pro-only features yet.

## Configure the test site

1. Sign in to [Chargily Pay](https://pay.chargily.com), select the Safra application, and switch to **Test Mode**.
2. Open **Developers Corner** and copy the **Secret API key**. The public key is not used for hosted checkout.
3. Add these values to `backend/.env` for local development and to the backend project's Vercel environment for deployment:

   ```dotenv
   CHARGILY_SECRET_KEY=test_sk_...
   CHARGILY_PRO_MONTHLY_AMOUNT_DZD=2500
   CHARGILY_PRO_YEARLY_AMOUNT_DZD=25000
   CHARGILY_RETURN_ORIGIN=https://safra-travel-dz.vercel.app
   CHARGILY_WEBHOOK_URL=https://safra-woad.vercel.app/api/v1/billing/chargily/webhook
   ```

   The test offers cost **2,500 DZD monthly** and **25,000 DZD yearly**. Both amounts are set on the backend; there is no amount input in the app.

4. In **Developers Corner → Webhooks**, register `https://safra-woad.vercel.app/api/v1/billing/chargily/webhook` for the Test Mode application. Chargily also accepts the per-checkout `webhook_endpoint` above. Use the deployed HTTPS backend, since Chargily cannot reach `127.0.0.1` on your computer.
5. Deploy the backend and website changes. The Android app opens Chargily's hosted page in the device browser and returns to the billing screen through the website's `/billing/return` App Link. If the App Link is not verified on a device, the return page has an **Open Safra** button.

## Verification and behavior

- The backend creates the checkout with the configured monthly or yearly amount. The key never reaches the mobile app.
- A signed webhook is checked against the exact raw request body. The backend then retrieves the complete checkout from Chargily and checks its recorded ID, amount, currency, test mode, and metadata. Repeated webhooks do not add time twice.
- When the app returns from the browser, it can also retrieve pending checkouts from Chargily and update the plan after a verified paid response. This is useful when testing against a local backend without a public webhook.
- Without a configured public webhook, the backend learns about a completed payment only when the agency opens the billing page and that reconciliation runs. Configure the webhook for deployed use so the plan also updates while the app is closed.
- If Pro is already active, **Renew Pro** starts another one-time payment. A paid month or year is added after the current expiry; the app does not charge automatically.
- The backend's existing daily cron downgrades expired Pro plans to Simple and sends the agency a notification. Agency profile and billing reads also enforce expiry immediately.
- The return website page never grants Pro from a URL query parameter.

The hosted database migration is `20261222_0019`. The Chargily test key was verified with a read-only Test Mode balance request. An unpaid 2,500 DZD checkout was also created successfully: Chargily confirmed the amount, DZD currency, test mode, hosted URL, and metadata. No payment was made during implementation. Run a new Android build and deploy the backend and website to test card payment and return navigation.
