import { formatTripPrice } from '../../../lib/trip-price';
import { Suspense } from "react";
import Image from "next/image";
import Link from "next/link";
import ApkDownload from "../../../components/apk-download";
import { getAgencyReviewPreview, getPublicTrip, tripImage } from "../../../lib/public-trip";
import { androidTripIntentUrl } from "../../../lib/app-link";
import { getSiteLocale } from "../../../lib/site-locale";
import { translate } from "../../../lib/site-i18n";
import LanguageSwitcher from "../../../components/language-switcher";
import "./trip-page.css";

const origin = (process.env.SAFRA_PUBLIC_SITE_URL || "https://safra-travel-dz.vercel.app").replace(/\/$/, "");
const date = (value, locale) => new Intl.DateTimeFormat(`${locale}-DZ`, { numberingSystem: "latn", day: "numeric", month: "long", year: "numeric", timeZone: "Africa/Algiers" }).format(new Date(value));
const price = (value, locale) => formatTripPrice(value, `${locale}-DZ`);

export const dynamic = "force-dynamic";

export async function generateMetadata({ params }) {
  const { tripId } = await params;
  const locale = await getSiteLocale();
  const t = (source) => translate(locale, source);
  const data = await getPublicTrip(tripId);
  if (!data?.trip) return { title: `${t("This trip is no longer available.")} | Safra`, robots: { index: false } };
  const title = `${data.trip.title} | Safra`;
  const summary = data.trip.description.replace(/\s+/g, " ").trim().slice(0, 115);
  const description = `${data.trip.departure_city} ${t("to")} ${data.trip.destination_city} · ${date(data.trip.starts_at, locale)}. ${summary}`;
  const images = [{ url: `${origin}/trips/${tripId}/opengraph-image`, width: 1200, height: 630, alt: `${data.trip.title} on Safra` }];
  return {
    title, description, alternates: { canonical: `${origin}/trips/${tripId}` },
    openGraph: { title, description, url: `${origin}/trips/${tripId}`, type: "website", siteName: "Safra", images },
    twitter: { card: "summary_large_image", title, description, images },
  };
}

async function AgencyReviewPreview({ agencyId, locale }) {
  const reviews = await getAgencyReviewPreview(agencyId);
  const t = (source) => translate(locale, source);
  const numbers = new Intl.NumberFormat(locale, { numberingSystem: "latn", maximumFractionDigits: 1 });
  return <section aria-label={t("Agency reviews")}>
    <h3>{t("Agency reviews")}</h3>
    {!reviews ? <p>{t("Reviews are unavailable.")}</p> : reviews.total === 0 ? <p>{t("No reviews yet")}</p> : <>
      <p>{numbers.format(reviews.average)} / {numbers.format(5)} · {t("Review count")} {numbers.format(reviews.total)}</p>
      <ul>{reviews.items.map((review, index) => <li key={index}>
        <span aria-label={`${numbers.format(review.rating)} / ${numbers.format(5)}`}>{"★".repeat(review.rating)}{"☆".repeat(5 - review.rating)}</span>
        {review.comment && <p dir="auto">{review.comment}</p>}
      </li>)}</ul>
    </>}
  </section>;
}

export default async function TripPage({ params }) {
  const { tripId } = await params;
  const locale = await getSiteLocale();
  const t = (source) => translate(locale, source);
  const data = await getPublicTrip(tripId);
  const trip = data?.trip;
  const cover = tripImage(data);
  const openApp = trip ? androidTripIntentUrl(tripId, origin) : null;
  return <main className="trip-landing" id="top">
    <a className="trip-skip" href="#trip-content">{t("Skip to trip details")}</a>
    <header className="trip-topbar">
      <Link className="trip-brand" href="/" aria-label={t("Safra home")}><Image src="/assets/safra-mark.svg" width={36} height={36} alt="" /> <span>safra</span></Link>
      <span className="trip-topbar-note">{t("YOUR NEXT JOURNEY STARTS HERE")}</span>
      <LanguageSwitcher locale={locale} />
      <a className="trip-topbar-link" href={openApp || "/#download"}>{trip ? t("Open in Safra") : t("Get the app")} <span aria-hidden="true">↗</span></a>
    </header>
    {!trip ? <section className="trip-unavailable" id="trip-content">
      <span className="trip-eyebrow">SAFRA / EXPEDITIONS</span>
      <h1>{data?.unavailable ? t("We couldn't load this trip.") : t("This trip is no longer available.")}</h1>
      <p>{data?.unavailable ? t("Please check your connection and try opening this page again.") : t("It may have ended, been cancelled, or its link may have changed. Explore Safra to find another journey.")}</p>
      {data?.unavailable ? <a className="trip-cta" href={`/trips/${tripId}`}>{t("Try again")} <span aria-hidden="true">↗</span></a> : <Link className="trip-cta" href="/trips">{t("Explore Safra")} <span aria-hidden="true">↗</span></Link>}
    </section> : <>
      <section className="trip-hero" aria-labelledby="trip-title">
        {/* The backend supplies a public cover URL; a plain image permits its CDN host. */}
        {/* eslint-disable-next-line @next/next/no-img-element */}
        <img className="trip-hero-image" src={cover || "/assets/preview-mountain-cover.webp"} alt="" />
        <div className="trip-hero-shade" aria-hidden="true" />
        <div className="trip-hero-inner">
          <span className="trip-eyebrow">SAFRA / {t("CURATED EXPEDITIONS")}</span>
          <p className="trip-agency">{t("An expedition by")} <strong>{data.agency?.name || t("Safra partner")}</strong></p>
          <h1 id="trip-title">{trip.title}</h1>
          <div className="trip-route"><span>{trip.departure_city}</span><span className="trip-route-line" aria-hidden="true" /><span>{trip.destination_city}</span></div>
          <div className="trip-hero-foot"><span>{date(trip.starts_at, locale)} — {date(trip.ends_at, locale)}</span><span>{locale === "ar" ? "الجزائر" : locale === "fr" ? "ALGÉRIE" : "ALGERIA"}</span></div>
        </div>
      </section>
      <div className="trip-body" id="trip-content">
        <section className="trip-story">
          <span className="trip-kicker">{t("THE JOURNEY")}</span>
          <h2>{t("A new place to remember.")}</h2>
          <p className="trip-description">{trip.description}</p>
          <div className="trip-journey-cta" id="open-in-safra">
            <span className="trip-kicker">{t("MAKE IT YOUR JOURNEY")}</span>
            <h3>{t("Ready to join this trip?")}</h3>
            <p>{t("Open this expedition in Safra to see the details and request your place.")}</p>
            <div className="trip-journey-actions">
              <a className="trip-cta trip-cta-main" href={openApp}>{t("Open this trip in Safra")} <span aria-hidden="true">↗</span></a>
              <ApkDownload locale={locale} primaryClassName="trip-download" />
            </div>
          </div>
          {trip.schedule_description && <><h3>{t("The plan")}</h3><p>{trip.schedule_description}</p></>}
          {trip.included_services?.length > 0 && <><h3>{t("Included in your trip")}</h3><ul>{trip.included_services.map((item, i) => <li key={`${item}-${i}`}>{item}</li>)}</ul></>}
          {data.agency?.id && <Suspense fallback={null}>
            <AgencyReviewPreview agencyId={data.agency.id} locale={locale} />
          </Suspense>}
        </section>
        <aside className="trip-aside" aria-label={t("Trip at a glance")}>
          <span className="trip-kicker">{t("AT A GLANCE")}</span>
          <div className="trip-fact"><span>{t("Departure")}</span><strong>{trip.departure_city}</strong><small>{trip.departure_location}</small></div>
          <div className="trip-fact"><span>{t("Destination")}</span><strong>{trip.destination_city}</strong><small>{trip.destination_location}</small></div>
          <div className="trip-fact"><span>{t("Dates")}</span><strong>{date(trip.starts_at, locale)}</strong><small>{t("to")} {date(trip.ends_at, locale)} · {trip.duration_days} {t(trip.duration_days === 1 ? "day" : "days")}</small></div>
          <div className="trip-fact trip-fact-price"><span>{t("Per traveler")}</span><strong>{price(trip.price_per_person_dzd, locale)} DZD</strong><small>{data.available_seats} {t("places available")}</small></div>
        </aside>
      </div>
    </>}
    <footer className="site-footer">
      <div className="shell footer-inner">
        <Link className="brand" href="/" aria-label={t("Safra home")}><span className="brand-symbol" aria-hidden="true" /><span>safra</span></Link>
        <p>{t("Organized travel across Algeria.")}</p>
        <a className="footer-top" href="#top">{t("Back to top")} <svg className="icon" viewBox="0 0 24 24" aria-hidden="true"><path d="M5 12h14m-6-6 6 6-6 6" /></svg></a>
      </div>
    </footer>
  </main>;
}
