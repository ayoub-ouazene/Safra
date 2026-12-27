import assert from "node:assert/strict";
import { test } from "node:test";
import { getAgencyReviewPreview, getPublicTrip, tripIdPattern, tripImage } from "../lib/public-trip.js";

test("trip URLs accept only UUID identifiers and reject invalid input before fetch", async () => {
  assert.equal(tripIdPattern.test("fcf2b4de-4675-4dea-aaf8-506029c8bd13"), true);
  assert.equal(await getPublicTrip("../agency/trips"), null);
});

test("public trip helper returns published future trips with a cover", async () => {
  const originalFetch = globalThis.fetch;
  globalThis.fetch = async () => ({ ok: true, json: async () => ({
    trip: { status: "published", starts_at: "2099-01-01T00:00:00Z" },
    media: [{ is_cover: true, url: "https://example.com/cover.jpg" }],
  }) });
  try {
    const data = await getPublicTrip("fcf2b4de-4675-4dea-aaf8-506029c8bd13");
    assert.equal(tripImage(data), "https://example.com/cover.jpg");
  } finally {
    globalThis.fetch = originalFetch;
  }
});

test("departed published trips are unavailable as share landing pages", async () => {
  const originalFetch = globalThis.fetch;
  globalThis.fetch = async () => ({ ok: true, json: async () => ({
    trip: { status: "published", starts_at: "2020-01-01T00:00:00Z" },
  }) });
  try {
    assert.equal(await getPublicTrip("fcf2b4de-4675-4dea-aaf8-506029c8bd13"), null);
  } finally {
    globalThis.fetch = originalFetch;
  }
});

test("agency review preview distinguishes empty, unavailable, and rated agencies", async (t) => {
  const id = "fcf2b4de-4675-4dea-aaf8-506029c8bd13";
  const empty = { average: null, total: 0, items: [] };
  const rated = { average: 4.5, total: 2, items: [{ rating: 4, comment: null }, { rating: 5, comment: "Great" }] };
  const fetch = t.mock.method(globalThis, "fetch", async (url) => {
    assert.ok(url.endsWith(`/agencies/${id}/reviews?limit=3`));
    return Response.json(empty);
  });
  assert.equal(await getAgencyReviewPreview("../me"), null);
  assert.equal(fetch.mock.callCount(), 0);
  assert.deepEqual(await getAgencyReviewPreview(id), empty);
  fetch.mock.mockImplementation(async () => Response.json(rated));
  assert.deepEqual(await getAgencyReviewPreview(id), rated);
  fetch.mock.mockImplementation(async () => new Response(null, { status: 503 }));
  assert.equal(await getAgencyReviewPreview(id), null);
});

test('trip prices preserve fractional dinars in each supported language', async () => {
  const { formatTripPrice } = await import('../lib/trip-price.js');
  for (const locale of ['en-DZ', 'fr-DZ', 'ar-DZ']) {
    const expected = new Intl.NumberFormat(locale, { numberingSystem: "latn", maximumFractionDigits: 2 });
    assert.doesNotMatch(formatTripPrice("2584.80", locale), /[٠-٩۰-۹]/);
    assert.equal(formatTripPrice('2584.80', locale), expected.format(2584.8));
    assert.equal(formatTripPrice('2584.00', locale), expected.format(2584));
  }
});
