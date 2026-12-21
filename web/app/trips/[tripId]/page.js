import Image from "next/image";
import Link from "next/link";
import { apkPath } from "../../../components/apk-path";
import { getPublicTrip, tripImage } from "../../../lib/public-trip";
import { androidTripIntentUrl } from "../../../lib/app-link";
import "./trip-page.css";

const origin = (process.env.SAFRA_PUBLIC_SITE_URL || "https://safra-travel-dz.vercel.app").replace(/\/$/, "");
const date = (value) => new Intl.DateTimeFormat("en-DZ", { day: "numeric", month: "long", year: "numeric", timeZone: "Africa/Algiers" }).format(new Date(value));
const price = (value) => new Intl.NumberFormat("en-DZ", { maximumFractionDigits: 0 }).format(Number(value));

export const dynamic = "force-dynamic";

export async function generateMetadata({ params }) {
  const { tripId } = await params;
  const data = await getPublicTrip(tripId);
  if (!data?.trip) return { title: "Trip unavailable | Safra", robots: { index: false } };
  const title = `${data.trip.title} | Safra`;
  const summary = data.trip.description.replace(/\s+/g, " ").trim().slice(0, 115);
  const description = `${data.trip.departure_city} to ${data.trip.destination_city} · ${date(data.trip.starts_at)}. ${summary}`;
  const images = [{ url: `${origin}/trips/${tripId}/opengraph-image`, width: 1200, height: 630, alt: `${data.trip.title} on Safra` }];
  return {
    title, description, alternates: { canonical: `${origin}/trips/${tripId}` },
    openGraph: { title, description, url: `${origin}/trips/${tripId}`, type: "website", siteName: "Safra", images },
    twitter: { card: "summary_large_image", title, description, images },
  };
}

export default async function TripPage({ params }) {
  const { tripId } = await params;
  const data = await getPublicTrip(tripId);
  const trip = data?.trip;
  const cover = tripImage(data);
  const openApp = trip ? androidTripIntentUrl(tripId, origin) : null;
  return <main className="trip-landing" id="top">
    <a className="trip-skip" href="#trip-content">Skip to trip details</a>
    <header className="trip-topbar">
      <Link className="trip-brand" href="/" aria-label="Safra home"><Image src="/assets/safra-mark.svg" width={36} height={36} alt="" /> <span>safra</span></Link>
      <span className="trip-topbar-note">YOUR NEXT JOURNEY STARTS HERE</span>
      <a className="trip-topbar-link" href={openApp || apkPath}>{trip ? "Open in Safra" : "Get the app"} <span aria-hidden="true">↗</span></a>
    </header>
    {!trip ? <section className="trip-unavailable" id="trip-content">
      <span className="trip-eyebrow">SAFRA / EXPEDITIONS</span>
      <h1>{data?.unavailable ? "We couldn't load this trip." : "This trip is no longer available."}</h1>
      <p>{data?.unavailable ? "Please check your connection and try opening this page again." : "It may have ended, been cancelled, or its link may have changed. Explore Safra to find another journey."}</p>
      {data?.unavailable ? <a className="trip-cta" href={`/trips/${tripId}`}>Try again <span aria-hidden="true">↗</span></a> : <Link className="trip-cta" href="/">Explore Safra <span aria-hidden="true">↗</span></Link>}
    </section> : <>
      <section className="trip-hero" aria-labelledby="trip-title">
        {/* The backend supplies a public cover URL; a plain image permits its CDN host. */}
        {/* eslint-disable-next-line @next/next/no-img-element */}
        <img className="trip-hero-image" src={cover || "/assets/sahara.webp"} alt="" />
        <div className="trip-hero-shade" aria-hidden="true" />
        <div className="trip-hero-inner">
          <span className="trip-eyebrow">SAFRA / CURATED EXPEDITIONS</span>
          <p className="trip-agency">An expedition by <strong>{data.agency?.name || "Safra partner"}</strong></p>
          <h1 id="trip-title">{trip.title}</h1>
          <div className="trip-route"><span>{trip.departure_city}</span><span className="trip-route-line" aria-hidden="true" /><span>{trip.destination_city}</span></div>
          <div className="trip-hero-foot"><span>{date(trip.starts_at)} — {date(trip.ends_at)}</span><span>ALGERIA</span></div>
        </div>
      </section>
      <div className="trip-body" id="trip-content">
        <section className="trip-story">
          <span className="trip-kicker">THE JOURNEY</span>
          <h2>A new place to remember.</h2>
          <p className="trip-description">{trip.description}</p>
          <div className="trip-journey-cta" id="open-in-safra">
            <span className="trip-kicker">MAKE IT YOUR JOURNEY</span>
            <h3>Ready to join this trip?</h3>
            <p>Open this expedition in Safra to see the details and request your place.</p>
            <div className="trip-journey-actions">
              <a className="trip-cta trip-cta-main" href={openApp}>Open this trip in Safra <span aria-hidden="true">↗</span></a>
              <a className="trip-download" href={apkPath} download="safra.apk">Download Safra for Android</a>
            </div>
          </div>
          {trip.schedule_description && <><h3>The plan</h3><p>{trip.schedule_description}</p></>}
          {trip.included_services?.length > 0 && <><h3>Included in your trip</h3><ul>{trip.included_services.map((item, i) => <li key={`${item}-${i}`}>{item}</li>)}</ul></>}
        </section>
        <aside className="trip-aside" aria-label="Trip at a glance">
          <span className="trip-kicker">AT A GLANCE</span>
          <div className="trip-fact"><span>Departure</span><strong>{trip.departure_city}</strong><small>{trip.departure_location}</small></div>
          <div className="trip-fact"><span>Destination</span><strong>{trip.destination_city}</strong><small>{trip.destination_location}</small></div>
          <div className="trip-fact"><span>Dates</span><strong>{date(trip.starts_at)}</strong><small>to {date(trip.ends_at)} · {trip.duration_days} {trip.duration_days === 1 ? "day" : "days"}</small></div>
          <div className="trip-fact trip-fact-price"><span>Per traveler</span><strong>{price(trip.price_per_person_dzd)} DZD</strong><small>{data.available_seats} places available</small></div>
        </aside>
      </div>
    </>}
    <footer className="site-footer">
      <div className="shell footer-inner">
        <Link className="brand" href="/" aria-label="Safra home"><span className="brand-symbol" aria-hidden="true" /><span>safra</span></Link>
        <p>Organized travel across Algeria.</p>
        <a className="footer-top" href="#top">Back to top <svg className="icon" viewBox="0 0 24 24" aria-hidden="true"><path d="M5 12h14m-6-6 6 6-6 6" /></svg></a>
      </div>
    </footer>
  </main>;
}
