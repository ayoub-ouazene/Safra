import Link from "next/link";
import { getPublicTrips } from "../lib/public-trips";
import { siteMessages } from "../lib/site-i18n";
import "./home-trip-preview.css";

export function HomeTripPreviewFallback() {
  return <section className="home-journeys" aria-hidden="true"><div className="shell"><div className="home-journeys-skeleton-heading" /><div className="home-journeys-skeleton-grid"><i /><i /><i /></div></div></section>;
}

export default async function HomeTripPreview({ locale }) {
  const t = siteMessages[locale].trips;
  const data = await getPublicTrips({ limit: 3 });
  const date = (value) => new Intl.DateTimeFormat(`${locale}-DZ`, { numberingSystem: "latn", day: "numeric", month: "short", year: "numeric", timeZone: "Africa/Algiers" }).format(new Date(value));
  return <section className="home-journeys" aria-labelledby="home-journeys-title">
    <div className="shell">
      <div className="home-journeys-heading" data-reveal><div><span className="home-journeys-kicker">{t.eyebrow}</span><h2 id="home-journeys-title">{t.title}</h2></div><p>{t.intro}</p></div>
      {data.items.length > 0 ? <div className="home-journeys-grid">{data.items.map((item) => <Link href={`/trips/${item.trip.id}`} className="home-journey" key={item.trip.id} data-reveal>
        {/* Public trip covers can come from different CDN hosts. */}
        {/* eslint-disable-next-line @next/next/no-img-element */}
        <img src={item.cover_image_url || "/assets/sahara.webp"} alt="" loading="lazy" />
        <span className="home-journey-shade" aria-hidden="true" />
        <span className="home-journey-date">{date(item.trip.starts_at)}</span>
        <span className="home-journey-copy"><small>{item.agency_name}</small><strong>{item.trip.title}</strong><span>{item.trip.departure_city} <span aria-hidden="true">→</span> {item.trip.destination_city}</span></span>
        <span className="home-journey-arrow" aria-hidden="true">↗</span>
      </Link>)}</div> : <div className="home-journeys-empty">{data.unavailable ? t.unavailableTitle : t.noTripsTitle}</div>}
      <div className="home-journeys-bottom"><span>{t.tripsLabel} / Safra</span><Link href="/trips">{t.tripsLabel}<span aria-hidden="true">↗</span></Link></div>
    </div>
  </section>;
}
