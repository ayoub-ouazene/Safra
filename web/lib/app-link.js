import { tripIdPattern } from "./public-trip.js";

const appLinkHost = "safra-travel-dz.vercel.app";
const androidPackage = "com.safra.app";

export function androidTripIntentUrl(tripId, fallbackOrigin = `https://${appLinkHost}`) {
  if (!tripIdPattern.test(tripId)) throw new Error("Invalid trip ID");
  const fallback = new URL(`/trips/${tripId}#open-in-safra`, fallbackOrigin).toString();
  return `intent://${appLinkHost}/trips/${tripId}#Intent;scheme=https;package=${androidPackage};S.browser_fallback_url=${encodeURIComponent(fallback)};end`;
}
