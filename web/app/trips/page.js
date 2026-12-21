import Image from "next/image";
import Link from "next/link";
import TripJoinLink from "../../components/trip-join-link";
import { apkPath } from "../../components/apk-path";
import { androidTripIntentUrl } from "../../lib/app-link";
import { getPublicTrips, normalizeTripSearch, tripsPerPage } from "../../lib/public-trips";
import { getSiteLocale } from "../../lib/site-locale";
import { siteMessages } from "../../lib/site-i18n";
import LanguageSwitcher from "../../components/language-switcher";
import "./trips.css";

const origin = (process.env.SAFRA_PUBLIC_SITE_URL || "https://safra-travel-dz.vercel.app").replace(/\/$/, "");

export const dynamic = "force-dynamic";

export async function generateMetadata() {
  const locale = await getSiteLocale();
  const t = siteMessages[locale].trips;
  return {
    title: `${t.title} | Safra`,
    description: t.intro,
    alternates: { canonical: `${origin}/trips` },
  };
}

function makeHref(page, query, sort) {
  const params = new URLSearchParams();
  if (page > 1) params.set("page", String(page));
  if (query) params.set("query", query);
  if (sort !== "starts_soon") params.set("sort", sort);
  const suffix = params.toString();
  return `/trips${suffix ? `?${suffix}` : ""}`;
}

function tripFormat(locale) {
  const code = `${locale}-DZ`;
  return {
    date: (value) => new Intl.DateTimeFormat(code, { day: "numeric", month: "short", year: "numeric", timeZone: "Africa/Algiers" }).format(new Date(value)),
    money: (value) => new Intl.NumberFormat(code, { maximumFractionDigits: 0 }).format(Number(value)),
    number: (value) => new Intl.NumberFormat(code).format(value),
  };
}

function TripCard({ item, index, t, format }) {
  const trip = item.trip;
  const href = `/trips/${trip.id}`;
  return <article className="journeys-card" style={{ "--card-index": index }}>
    <Link className="journeys-card-photo" href={href} aria-label={`${t.viewTrip}: ${trip.title}`}>
      {/* Public trip covers can be served by different CDN hosts. */}
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img src={item.cover_image_url || "/assets/sahara.webp"} alt="" loading="lazy" />
      <span className="journeys-photo-gradient" aria-hidden="true" />
      <span className="journeys-date-badge">{format.date(trip.starts_at)}</span>
    </Link>
    <div className="journeys-card-body">
      <span className="journeys-card-overline">{item.agency_name}</span>
      <h2><Link href={href}>{trip.title}</Link></h2>
      <p className="journeys-route"><span>{trip.departure_city}</span><span aria-hidden="true" className="journeys-route-arrow">→</span><span>{trip.destination_city}</span></p>
      <p className="journeys-card-description">{trip.description}</p>
      <div className="journeys-card-bottom">
        <div><span>{t.perTraveler}</span><strong>{format.money(trip.price_per_person_dzd)} <small>DZD</small></strong></div>
        <span className="journeys-seat-count">{format.number(item.available_seats)} {t.seatsLeft}</span>
      </div>
      <div className="journeys-card-actions">
        <Link href={href} className="journeys-details-link">{t.viewTrip}<span aria-hidden="true">↗</span></Link>
        <TripJoinLink href={`${href}#open-in-safra`} intentHref={androidTripIntentUrl(trip.id, origin)} className="journeys-join-link">{t.joinTrip}<span aria-hidden="true">→</span></TripJoinLink>
      </div>
    </div>
  </article>;
}

export default async function TripsPage({ searchParams }) {
  const locale = await getSiteLocale();
  const t = siteMessages[locale].trips;
  const { page, query, sort } = normalizeTripSearch(await searchParams);
  const data = await getPublicTrips({ page: String(page), query, sort });
  const format = tripFormat(locale);
  const featured = page === 1 && !query ? data.items[0] : null;
  const cards = featured ? data.items.slice(1) : data.items;
  const next = data.hasMore ? makeHref(page + 1, query, sort) : null;
  const previous = page > 1 ? makeHref(page - 1, query, sort) : null;

  return <main className="journeys-site" id="top" lang={locale} dir={locale === "ar" ? "rtl" : "ltr"}>
    <a className="journeys-skip" href="#journeys-list">{t.departures}</a>
    <header className="journeys-header">
      <div className="journeys-shell journeys-header-inner">
        <Link className="journeys-brand" href="/" aria-label="Safra"><Image src="/assets/safra-mark.svg" width={42} height={42} alt="" /><span>safra</span></Link>
        <nav aria-label="Main navigation"><Link href="/">{t.backHome}</Link><span aria-hidden="true">/</span><span aria-current="page">{t.departures}</span></nav>
        <div className="journeys-header-actions"><LanguageSwitcher locale={locale} /><a href={apkPath} className="journeys-header-download">{t.downloadApp}<span aria-hidden="true">↗</span></a></div>
      </div>
    </header>

    <section className="journeys-hero journeys-shell">
      <div className="journeys-hero-copy">
        <span className="journeys-kicker"><span className="journeys-kicker-line" />{t.eyebrow}</span>
        <h1>{t.title}</h1>
        <p>{t.intro}</p>
        <a className="journeys-hero-anchor" href="#journeys-list">{t.departures}<span aria-hidden="true">↓</span></a>
        <div className="journeys-hero-number"><strong>{!data.unavailable ? format.number(data.total) : "—"}</strong><span>{t.departures}</span></div>
      </div>
      <div className="journeys-hero-art" aria-hidden="true">
        {/* eslint-disable-next-line @next/next/no-img-element */}
        <img src={featured?.cover_image_url || "/assets/sahara.webp"} alt="" />
        <div className="journeys-hero-art-shade" />
        <div className="journeys-art-stamp"><span>SAFRA</span><span>ALGERIA</span></div>
        {featured && <div className="journeys-feature-caption"><span>{t.featured}</span><strong>{featured.trip.title}</strong><small>{featured.trip.destination_city}</small></div>}
      </div>
    </section>

    <section className="journeys-content" id="journeys-list">
      <div className="journeys-shell">
        <div className="journeys-content-heading"><div><span className="journeys-section-index">01 / {t.departures}</span><h2>{t.departures}</h2></div><span className="journeys-total">{!data.unavailable && `${format.number(data.total)} ${t.departures}`}</span></div>
        <form className="journeys-filters" action="/trips" method="get" role="search">
          <label className="journeys-search"><span>{t.searchLabel}</span><input type="search" name="query" defaultValue={query} placeholder={t.searchPlaceholder} maxLength={120} /></label>
          <label className="journeys-sort"><span>{t.sortLabel}</span><select name="sort" defaultValue={sort}><option value="starts_soon">{t.soonest}</option><option value="price_low_to_high">{t.priceLow}</option><option value="price_high_to_low">{t.priceHigh}</option></select></label>
          <button type="submit">{t.searchButton}<span aria-hidden="true">↗</span></button>
        </form>

        {data.unavailable ? <div className="journeys-empty" role="status"><span className="journeys-empty-icon" aria-hidden="true">↗</span><h3>{t.unavailableTitle}</h3><p>{t.unavailableBody}</p><Link href={makeHref(page, query, sort)}>{t.retry}<span aria-hidden="true">→</span></Link></div>
          : data.items.length === 0 ? <div className="journeys-empty" role="status"><span className="journeys-empty-icon" aria-hidden="true">○</span><h3>{t.noTripsTitle}</h3><p>{t.noTripsBody}</p>{query && <Link href="/trips">{t.clearSearch}<span aria-hidden="true">→</span></Link>}{previous && <Link href={previous}>{t.previous}<span aria-hidden="true">←</span></Link>}</div>
          : <>
            {featured && <article className="journeys-featured">
              <Link href={`/trips/${featured.trip.id}`} className="journeys-featured-image" aria-label={`${t.viewTrip}: ${featured.trip.title}`}>
                {/* eslint-disable-next-line @next/next/no-img-element */}
                <img src={featured.cover_image_url || "/assets/sahara.webp"} alt="" loading="lazy" />
              </Link>
              <div className="journeys-featured-copy"><span className="journeys-featured-tag">{t.featured} / {format.date(featured.trip.starts_at)}</span><h3>{featured.trip.title}</h3><p className="journeys-featured-route">{featured.trip.departure_city}<span aria-hidden="true">→</span>{featured.trip.destination_city}</p><p className="journeys-featured-description">{featured.trip.description}</p><div className="journeys-featured-foot"><span><strong>{format.money(featured.trip.price_per_person_dzd)} DZD</strong> / {t.perTraveler}</span><TripJoinLink href={`/trips/${featured.trip.id}#open-in-safra`} intentHref={androidTripIntentUrl(featured.trip.id, origin)} className="journeys-featured-cta">{t.joinTrip}<span aria-hidden="true">↗</span></TripJoinLink></div></div>
            </article>}
            {cards.length > 0 && <div className="journeys-grid">{cards.map((item, index) => <TripCard key={item.trip.id} item={item} index={index} t={t} format={format} />)}</div>}
            {(previous || next) && <nav className="journeys-pagination" aria-label="Pagination">{previous ? <Link href={previous}><span aria-hidden="true">←</span>{t.previous}</Link> : <span /> }<span>{t.page} {format.number(page)} / {format.number(Math.max(1, Math.ceil(data.total / tripsPerPage)))}</span>{next ? <Link href={next}>{t.next}<span aria-hidden="true">→</span></Link> : <span />}</nav>}
          </>}
      </div>
    </section>
    <footer className="journeys-footer"><div className="journeys-shell journeys-footer-inner"><Link className="journeys-brand" href="/"><Image src="/assets/safra-mark.svg" width={38} height={38} alt="" /><span>safra</span></Link><p>{t.footerTagline}</p><Link href="/">{t.backHome}<span aria-hidden="true">↗</span></Link></div></footer>
  </main>;
}
