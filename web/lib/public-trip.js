const api = process.env.SAFRA_PUBLIC_API_URL || "https://safra-woad.vercel.app/api/v1";

export const tripIdPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

export async function getPublicTrip(id) {
  if (!tripIdPattern.test(id)) return null;
  try {
    const response = await fetch(`${api}/trips/${encodeURIComponent(id)}`, {
      cache: "no-store",
      signal: AbortSignal.timeout(7000),
    });
    if (response.status === 404) return null;
    if (!response.ok) return { unavailable: true };
    const data = await response.json();
    if (!data?.trip || data.trip.status !== "published" ||
        !(Date.parse(data.trip.starts_at) > Date.now())) return null;
    return data;
  } catch {
    return { unavailable: true };
  }
}

export async function getAgencyReviewPreview(agencyId) {
  if (!tripIdPattern.test(agencyId || "")) return null;
  try {
    const response = await fetch(`${api}/agencies/${agencyId}/reviews?limit=3`, {
      cache: "no-store",
      signal: AbortSignal.timeout(7000),
    });
    if (!response.ok) return null;
    return await response.json();
  } catch {
    return null;
  }
}

export function tripImage(data) {
  return data?.media?.find((item) => item.is_cover)?.url || null;
}
