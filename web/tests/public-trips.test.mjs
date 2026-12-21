import assert from "node:assert/strict";
import { test } from "node:test";
import { getPublicTrips, normalizeTripSearch, tripsPerPage } from "../lib/public-trips.js";

const tripId = "fcf2b4de-4675-4dea-aaf8-506029c8bd13";

test("trip listing accepts only bounded search parameters", () => {
  assert.deepEqual(normalizeTripSearch({ page: "2", query: "  desert  ", sort: "price_low_to_high" }),
    { page: 2, query: "desert", sort: "price_low_to_high" });
  assert.deepEqual(normalizeTripSearch({ page: "-5", sort: "unknown" }),
    { page: 1, query: "", sort: "starts_soon" });
});

test("public listing requests future trips and keeps only joinable results", async () => {
  const originalFetch = globalThis.fetch;
  let requested;
  globalThis.fetch = async (url) => {
    requested = new URL(url);
    return { ok: true, json: async () => ({
      items: [
        { trip: { id: tripId, status: "published", starts_at: "2099-01-01T00:00:00Z" }, available_seats: 3 },
        { trip: { id: tripId, status: "published", starts_at: "2020-01-01T00:00:00Z" }, available_seats: 3 },
        { trip: { id: tripId, status: "published", starts_at: "2099-01-01T00:00:00Z" }, available_seats: 0 },
      ],
      total: 19,
      has_more: true,
    }) };
  };
  try {
    const data = await getPublicTrips({ page: "2", query: "  Sahara ", sort: "price_low_to_high" });
    assert.equal(requested.pathname.endsWith("/trips"), true);
    assert.equal(requested.searchParams.get("offset"), String(tripsPerPage));
    assert.equal(requested.searchParams.get("available_only"), "true");
    assert.equal(requested.searchParams.get("query"), "Sahara");
    assert.equal(data.items.length, 1);
    assert.equal(data.hasMore, true);
  } finally {
    globalThis.fetch = originalFetch;
  }
});
