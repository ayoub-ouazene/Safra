import { readFile } from "node:fs/promises";
import { join } from "node:path";
import { ImageResponse } from "next/og";
import { getPublicTrip, tripImage } from "../../../lib/public-trip";

export const runtime = "nodejs";
export const dynamic = "force-dynamic";
export const alt = "Safra trip invitation";
export const size = { width: 1200, height: 630 };
export const contentType = "image/png";

async function coverDataUrl(url) {
  if (!url) return null;
  try {
    const source = new URL(url);
    if (source.protocol !== "https:") return null;
    const response = await fetch(source, { signal: AbortSignal.timeout(5000) });
    const type = response.headers.get("content-type")?.split(";")[0];
    if (!response.ok || !["image/jpeg", "image/png", "image/webp"].includes(type)) return null;
    if (Number(response.headers.get("content-length") || 0) > 5_000_000) return null;
    const bytes = Buffer.from(await response.arrayBuffer());
    if (bytes.length > 5_000_000) return null;
    return `data:${type};base64,${bytes.toString("base64")}`;
  } catch {
    return null;
  }
}

export default async function OpenGraphImage({ params }) {
  const { tripId } = await params;
  const data = await getPublicTrip(tripId);
  const trip = data?.trip;
  const cover = await coverDataUrl(tripImage(data));
  const title = trip?.title || "Explore Algeria with Safra";
  const route = trip ? `${trip.departure_city}  →  ${trip.destination_city}` : "A new journey awaits";
  const date = trip ? new Intl.DateTimeFormat("en-DZ", { day: "numeric", month: "short", year: "numeric", timeZone: "Africa/Algiers" }).format(new Date(trip.starts_at)) : "";
  const fonts = [{ name: "Safra Inter", data: await readFile(join(process.cwd(), "public", "assets", "inter-semibold.ttf")), weight: 600, style: "normal" }];

  return new ImageResponse(
    <div style={{ display: "flex", width: "100%", height: "100%", backgroundColor: "#12261f", color: "#ffffff", fontFamily: "Safra Inter", position: "relative", overflow: "hidden" }}>
      {cover && <img src={cover} alt="" style={{ position: "absolute", width: "100%", height: "100%", objectFit: "cover" }} />}
      <div style={{ position: "absolute", width: "100%", height: "100%", backgroundImage: "linear-gradient(90deg, rgba(11, 30, 23, 0.94) 0%, rgba(11, 30, 23, 0.73) 50%, rgba(11, 30, 23, 0.28) 100%), linear-gradient(0deg, rgba(11, 30, 23, 0.72), transparent 55%)" }} />
      <div style={{ position: "relative", display: "flex", flexDirection: "column", width: "100%", padding: "54px 64px 52px" }}>
        <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", width: "100%" }}>
          <div style={{ display: "flex", alignItems: "center", fontSize: 32, letterSpacing: "-2px" }}><div style={{ display: "flex", width: 13, height: 13, borderRadius: 999, backgroundColor: "#d4f58d", marginRight: 12 }} />safra</div>
          <div style={{ fontSize: 15, letterSpacing: "4px", color: "#d4f58d" }}>CURATED EXPEDITIONS</div>
        </div>
        <div style={{ display: "flex", flexDirection: "column", marginTop: "auto", maxWidth: 950 }}>
          <div style={{ fontSize: 19, letterSpacing: "3px", color: "#d4f58d", marginBottom: 20 }}>DISCOVER YOUR NEXT JOURNEY</div>
          <div style={{ fontSize: title.length > 55 ? 56 : title.length > 32 ? 68 : 82, lineHeight: 1.06, letterSpacing: "-3px", marginBottom: 27 }}>{title}</div>
          <div style={{ display: "flex", alignItems: "center", fontSize: 24, color: "#f2f1df" }}>{route}</div>
          <div style={{ display: "flex", justifyContent: "space-between", width: "100%", borderTop: "1px solid rgba(255,255,255,.55)", marginTop: 31, paddingTop: 18, fontSize: 17, letterSpacing: "1px", color: "#d9e5d7" }}>
            <span>{date}</span><span>{trip?.agency?.name || data?.agency?.name || "SAFRA · ALGERIA"}</span>
          </div>
        </div>
      </div>
    </div>,
    { ...size, fonts, headers: { "Cache-Control": "no-store" } },
  );
}
