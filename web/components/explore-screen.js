"use client";

import { useEffect, useRef, useState } from "react";
import coastCover from "../public/assets/preview-coast-cover.webp";
import mountainCover from "../public/assets/preview-mountain-cover.webp";
import sahara from "../public/assets/sahara-hero.webp";
import saharaMobile from "../public/assets/sahara-small.webp";
import { phoneCopy } from "../lib/phone-copy";
import { demoCopy } from "../lib/demo-copy";
import { translate } from "../lib/site-i18n";

const categories = ["All trips", "Sahara", "Hiking", "Coast"];

const upcomingTrips = [
  {
    image: mountainCover,
    title: "Mountain trail escape",
    lead: "Hiking · Day trip",
    label: "Tell Atlas",
    heading: "A day in the mountains",
    rows: [["pin", "Leaves from Algiers", "Meeting point shared by the agency"], ["calendar", "Day trip", "Guided walk and time for lunch"]],
  },
  {
    image: coastCover,
    title: "A weekend by the sea",
    lead: "Coast · 2 days",
    label: "Jijel coast",
    heading: "Along the Mediterranean",
    rows: [["pin", "Leaves from Algiers", "Meeting point shared by the agency"], ["calendar", "2 days", "Coastal stops and an overnight stay"]],
  },
];

const navigation = [
  { icon: "compass", label: "Explore" },
  { icon: "ticket", label: "Bookings" },
  { icon: "bell", label: "Alerts" },
  { icon: "user", label: "Profile" },
];

function ScreenIcon({ name }) {
  return <svg className="icon" aria-hidden="true"><use href={`#icon-${name}`} /></svg>;
}

function TripPhoto({ image, priority }) {
  const photo = <img src={image.src} width={image.width} height={image.height} alt="" loading={priority ? "eager" : "lazy"} />;
  if (image !== sahara) return photo;
  return <picture><source media="(max-width: 48rem)" srcSet={saharaMobile.src} />{photo}</picture>;
}

function ExplorePage({ priority, onTripSelect, onFeatured, locale }) {
  const t = (source) => translate(locale, source);
  return (
    <div className="explore-content phone-screen-enter">
        <div className="explore-heading">
          <div><span>{t("Explore")}</span><strong>{t("Find your next trip")}</strong></div>
          <img src="/assets/safra-mark.svg" alt="" width="48" height="31" />
        </div>
        <div className="explore-search">
          <span><ScreenIcon name="search" /> {t("Search trips or places")}</span>
          <span><ScreenIcon name="tune" /></span>
        </div>
        <div className="explore-categories">
          {categories.map((category) => <span key={category}>{t(category)}</span>)}
        </div>
        <button type="button" className="explore-feature" onClick={onFeatured}>
          <span className="explore-feature-photo">
            <TripPhoto image={sahara} priority={priority} />
            <span className="explore-feature-label">{t("Featured trip")}</span>
            <span className="explore-feature-heading">
              <span><ScreenIcon name="pin" /> {phoneCopy[locale].city}</span>
              <strong>{t("Into the dunes")}</strong>
            </span>
          </span>
          <span className="explore-feature-details">
            <span><ScreenIcon name="calendar" /> {phoneCopy[locale].duration}</span>
            <strong>{phoneCopy[locale].fare}</strong>
          </span>
        </button>
        <div className="explore-upcoming-title">
          <strong>{t("Upcoming trips")}</strong>
          <a href="/trips">{t("View all")} <ScreenIcon name="arrow" /></a>
        </div>
        <div className="explore-upcoming">
          {upcomingTrips.map((trip, index) => (
            <button className="explore-trip" key={trip.title} data-trip={index} type="button" onClick={() => onTripSelect(trip)}>
              <TripPhoto image={trip.image} priority={priority} />
              <span className="explore-trip-copy"><strong>{t(trip.title)}</strong><span>{t(trip.lead)}</span></span>
              <ScreenIcon name="chevron" />
            </button>
          ))}
        </div>
    </div>
  );
}

const previews = {
  Alerts: {
    title: "Trip updates",
    lead: "Announcements and booking activity",
    image: coastCover,
    label: "Agency announcement",
    heading: "Departure details",
    rows: [["bell", "Meeting point updated", "Check your coastal trip details"], ["ticket", "Reservation confirmed", "Into the dunes"]],
  },
  Profile: {
    title: "My profile",
    lead: "Manage your Safra preferences",
    image: mountainCover,
    label: "Traveler account",
    rows: [["language", "App language"], ["offline", "Offline access", "Saved trips and reservations"]],
  },
};

// A decorative sample only. No passenger data or encoded ticket is used.
function TicketMark() {
  return <svg className="phone-ticket-mark" viewBox="0 0 23 23" fill="currentColor" aria-hidden="true">
    {[[1,1], [15,1], [1,15]].map(([x,y]) => (
      <g key={x + "-" + y} transform={"translate(" + x + " " + y + ")"}>
        <rect width="7" height="7" rx="1.4" />
        <rect width="5" height="5" rx=".7" x="1" y="1" fill="white" />
        <rect width="3" height="3" rx=".5" x="2" y="2" />
      </g>
    ))}
    <path d="M9 1h2v3H9zm3 2h2v4h-2zM9 6h2v3H9zM1 9h4v2H1zm5 1h4v2H6zm-4 2h2v2H2zm4 1h2v1H6zm5-4h3v4h-3zm4 0h3v2h-3zm4 1h3v3h-3zm-4 2h2v3h-2zm-6 2h4v2H9zm1 3h2v5h-2zm3 2h3v3h-3zm1-3h4v2h-4zm5-2h3v2h-3zm1 3h2v5h-2zm-3 2h2v2h-2z"/>
  </svg>;
}

function PhoneTour({ booking, locale, onExit }) {
  const t = text => translate(locale, text);
  const copy = phoneCopy[locale];
  const [index, setIndex] = useState(0);
  const screens = booking ? ["booking", "ticket"] : ["trip", "route", "form"];
  const step = screens[index];
  const actions = { trip: copy.itinerary, route: copy.request, booking: copy.ticket };
  const action = actions[step];
  const titles = {
    booking: t("My bookings"), ticket: copy.sample, trip: t("Into the dunes"),
    route: copy.itinerary, form: t("Trip registration"),
  };

  return <div className="phone-tour">
    <div className="phone-sheet phone-screen-enter" key={step} aria-live="polite">
      <strong className="phone-sheet-title">{titles[step]}</strong>
      {step === "ticket" ? (
        <div className="phone-pass">
          <strong>{copy.city}</strong>
          <TicketMark />
          <span>{copy.day}</span>
        </div>
      ) : (
        <>
          <div className="explore-feature-photo">
            <TripPhoto image={sahara} priority />
            <div className="explore-feature-heading"><strong>{copy.city}</strong></div>
          </div>
          {step === "trip" && <>
            <div className="phone-pair"><span>{copy.duration}</span><span>{copy.seats}</span></div>
            <p>{copy.activities}</p>
            <div className="phone-pair"><span>{copy.perPerson}</span><strong>{copy.fare}</strong></div>
          </>}
          {step === "route" && <div className="phone-itinerary">
            <strong>{copy.route}</strong>
            <span>{copy.from}</span>
            <span>{copy.to}</span>
          </div>}
          {step === "form" && copy.fields.map(field =>
            <span key={field} className="phone-field">{field}</span>
          )}
          {step === "booking" && <>
            <div className="phone-pair"><strong>{t("Confirmed")}</strong><span>{copy.participant}</span></div>
            <p>{copy.from}</p>
            <strong>{copy.to}</strong>
          </>}
        </>
      )}
    </div>
    <div className="phone-actions">
      <button type="button" className="phone-back" aria-label={demoCopy[locale].previous}
        onClick={() => index ? setIndex(index - 1) : onExit()}>
        <ScreenIcon name="arrow" />
      </button>
      <button type="button" onClick={() => action ? setIndex(index + 1) : onExit()}>
        {action || t("Explore")}<ScreenIcon name="chevron" />
      </button>
    </div>
  </div>;
}

export default function ExploreScreen({ priority = false, locale = "en" }) {
  const t = (source) => translate(locale, source);
  const [active, setActive] = useState("Explore");
  const [trip, setTrip] = useState(null);
  const screen = useRef(null);
  const nextFocus = useRef(null);
  const page = trip ?? previews[active];

  function showFeatured() {
    nextFocus.current = ".phone-actions button:last-child";
    setActive("Djanet");
  }

  function exitTour() {
    nextFocus.current = ".explore-feature";
    setActive("Explore");
  }

  useEffect(() => {
    if (nextFocus.current) {
      screen.current.querySelector(nextFocus.current)?.focus({ preventScroll: true });
      nextFocus.current = null;
    }
  }, [trip, active]);

  function openTrip(selected) {
    nextFocus.current = ".phone-back";
    setTrip(selected);
  }

  function closeTrip() {
    nextFocus.current = `[data-trip="${upcomingTrips.indexOf(trip)}"]`;
    setTrip(null);
  }

  return (
    <div ref={screen} className="explore-screen" role="region" aria-label={t("Interactive Safra app preview")}>
      <div className="explore-status" aria-hidden="true">
        <span>9:41</span>
        <div><i className="explore-signal" /><i className="explore-battery" /></div>
      </div>
      {active === "Bookings" || active === "Djanet" ? (
        <PhoneTour key={active} booking={active === "Bookings"} locale={locale} onExit={exitTour} />
      ) : page ? (
        <div className="phone-section phone-screen-enter" key={page.title} aria-label={t(page.title)}>
          <div className="phone-section-title">
            {trip && (
              <button className="phone-back" type="button" onClick={closeTrip}>
                <ScreenIcon name="arrow" /> {t("Explore")}
              </button>
            )}
            <strong>{t(page.title)}</strong>
            <span>{t(page.lead)}</span>
          </div>
          <div className="explore-feature-photo">
            <TripPhoto image={page.image} priority />
            <span className="explore-feature-label">{t(page.label)}</span>
            <div className="explore-feature-heading"><strong>{page === previews.Profile ? phoneCopy[locale].traveler : t(page.heading)}</strong></div>
          </div>
          <div className="phone-section-list">
            {page.rows.map(([icon, title, detail]) => (
              <div key={title}>
                <span className="phone-row-icon"><ScreenIcon name={icon} /></span>
                <span><strong>{t(title)}</strong><small>{icon === "language" ? phoneCopy[locale].language : t(detail)}</small></span>
              </div>
            ))}
          </div>
        </div>
      ) : <ExplorePage priority={priority} onTripSelect={openTrip} onFeatured={showFeatured} locale={locale} />}
      <div className="explore-nav" role="group" aria-label={t("Preview app screens")}>
        {navigation.map(({ icon, label }) => (
          <button key={label} type="button" aria-pressed={active === label || (active === "Djanet" && label === "Explore")} onClick={() => { setActive(label); setTrip(null); }}>
            <ScreenIcon name={icon} />
            {t(label)}
          </button>
        ))}
      </div>
    </div>
  );
}
