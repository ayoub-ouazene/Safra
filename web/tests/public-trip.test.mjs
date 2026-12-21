import assert from "node:assert/strict";
import { test } from "node:test";
import { getPublicTrip, tripIdPattern, tripImage } from "../lib/public-trip.js";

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
