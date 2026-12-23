import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { test } from "node:test";
import { androidTripIntentUrl } from "../lib/app-link.js";

test("the website open action targets the installed Android app and falls back to the trip page", () => {
  const tripId = "fcf2b4de-4675-4dea-aaf8-506029c8bd13";
  const intent = androidTripIntentUrl(tripId);
  assert.match(intent, new RegExp(`^intent://safra-travel-dz\\.vercel\\.app/trips/${tripId}#Intent;scheme=https;package=com\\.safra\\.app;`));
  assert.match(intent, /S\.browser_fallback_url=https%3A%2F%2Fsafra-travel-dz\.vercel\.app%2Ftrips%2F/);
  assert.match(intent, /%23open-in-safra/);
  assert.doesNotMatch(intent, /downloads%2Fsafra\.apk/);
});

test("the shared trip page offers all Android downloads, including when the trip is unavailable", async () => {
  const page = await readFile(new URL("../app/trips/[tripId]/page.js", import.meta.url), "utf8");
  assert.match(page, /<ApkDownload locale=\{locale\} primaryClassName="trip-download" \/>/);
  assert.match(page, /href=\{openApp \|\| "\/#download"\}/);
});
