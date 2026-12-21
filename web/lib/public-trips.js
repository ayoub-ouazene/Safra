import { tripIdPattern } from "./public-trip.js";

const api = process.env.SAFRA_PUBLIC_API_URL || "https://safra-woad.vercel.app/api/v1";

export const tripsPerPage = 9;
export const tripSorts = new Set(["starts_soon", "price_low_to_high", "price_high_to_low"]);

export function normalizeTripSearch(input = {}) {
  const rawPage = typeof input.page === "string" ? input.page : "1";
  const page = /^\d{1,5}$/.test(rawPage) ? Math.max(1, Number(rawPage)) : 1;
  const query = typeof input.query === "string" ? input.query.trim().slice(0, 120) : "";
  const sort = tripSorts.has(input.sort) ? input.sort : "starts_soon";
  return { page, query, sort };
}

export async function getPublicTrips(input = {}) {
  const { page, query, sort } = normalizeTripSearch(input);
  const limit = Number.isInteger(input.limit) ? Math.max(1, Math.min(100, input.limit)) : tripsPerPage;
  const params = new URLSearchParams({
    limit: String(limit),
    offset: String((page - 1) * limit),
    sort_by: sort,
    available_only: "true",
  });
  if (query) params.set("query", query);

  try {
    const response = await fetch(`${api}/trips?${params}`, {
      cache: "no-store",
      signal: AbortSignal.timeout(7000),
    });
    if (!response.ok) return { unavailable: true, items: [], total: 0, hasMore: false, page, query, sort };
    const data = await response.json();
    const now = Date.now();
    const items = Array.isArray(data?.items) ? data.items.filter((item) =>
      tripIdPattern.test(item?.trip?.id || "") &&
      item.trip.status === "published" &&
      Date.parse(item.trip.starts_at) > now &&
      Number(item.available_seats) > 0
    ) : [];
    return {
      unavailable: false,
      items,
      total: Number.isFinite(Number(data?.total)) ? Math.max(0, Number(data.total)) : items.length,
      hasMore: data?.has_more === true,
      page,
      query,
      sort,
    };
  } catch {
    return { unavailable: true, items: [], total: 0, hasMore: false, page, query, sort };
  }
}
