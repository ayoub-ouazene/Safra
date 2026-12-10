"use client";

import { useEffect, useRef, useState } from "react";
import coast from "../public/assets/preview-coast.webp";
import coastCover from "../public/assets/preview-coast-cover.webp";
import mountain from "../public/assets/preview-mountain.webp";
import mountainCover from "../public/assets/preview-mountain-cover.webp";
import sahara from "../public/assets/preview-sahara.webp";

const categories = ["All trips", "Sahara", "Hiking", "Coast"];

const upcomingTrips = [
  {
    thumbnail: mountain,
    image: mountainCover,
    title: "Mountain trail escape",
    lead: "Hiking · Day trip",
    label: "Tell Atlas",
    heading: "A day in the mountains",
    rows: [["pin", "Leaves from Algiers", "Meeting point shared by the agency"], ["calendar", "Day trip", "Guided walk and time for lunch"]],
  },
  {
    thumbnail: coast,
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
  return <img src={image.src} width={image.width} height={image.height} alt="" loading={priority ? "eager" : "lazy"} />;
}

function ExplorePage({ priority, onTripSelect }) {
  return (
    <div className="explore-content phone-screen-enter">
        <div className="explore-heading">
          <div><span>Explore</span><strong>Find your next trip</strong></div>
          <img src="/assets/safra-mark.svg" alt="" width="48" height="31" />
        </div>
        <div className="explore-search">
          <span><ScreenIcon name="search" /> Search trips or places</span>
          <span><ScreenIcon name="tune" /></span>
        </div>
        <div className="explore-categories">
          {categories.map((category) => <span key={category}>{category}</span>)}
        </div>
        <div className="explore-feature">
          <div className="explore-feature-photo">
            <TripPhoto image={sahara} priority={priority} />
            <span className="explore-feature-label">Featured trip</span>
            <div className="explore-feature-heading">
              <span><ScreenIcon name="pin" /> Taghit</span>
              <strong>Into the dunes</strong>
            </div>
          </div>
          <div className="explore-feature-details">
            <span><ScreenIcon name="calendar" /> 3 days</span>
            <strong>18,500 DZD</strong>
          </div>
        </div>
        <div className="explore-upcoming-title">
          <strong>Upcoming trips</strong>
          <span>View all <ScreenIcon name="arrow" /></span>
        </div>
        <div className="explore-upcoming">
          {upcomingTrips.map((trip, index) => (
            <button className="explore-trip" key={trip.title} data-trip={index} type="button" onClick={() => onTripSelect(trip)}>
              <TripPhoto image={trip.thumbnail} priority={priority} />
              <span className="explore-trip-copy"><strong>{trip.title}</strong><span>{trip.lead}</span></span>
              <ScreenIcon name="chevron" />
            </button>
          ))}
        </div>
    </div>
  );
}

const previews = {
  Bookings: {
    title: "My bookings",
    lead: "Your upcoming reservations",
    image: sahara,
    label: "Confirmed",
    heading: "Into the dunes",
    rows: [["calendar", "Taghit · 3 days", "Departure from Algiers"], ["ticket", "A weekend by the sea", "Request in review"]],
  },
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
    heading: "Amel B.",
    rows: [["language", "App language", "English"], ["offline", "Offline access", "Saved trips and reservations"]],
  },
};

export default function ExploreScreen({ priority = false }) {
  const [active, setActive] = useState("Explore");
  const [trip, setTrip] = useState(null);
  const screen = useRef(null);
  const nextFocus = useRef(null);
  const page = trip ?? previews[active];

  useEffect(() => {
    if (nextFocus.current) {
      screen.current.querySelector(nextFocus.current)?.focus({ preventScroll: true });
      nextFocus.current = null;
    }
  }, [trip]);

  function openTrip(selected) {
    nextFocus.current = ".phone-back";
    setTrip(selected);
  }

  function closeTrip() {
    nextFocus.current = `[data-trip="${upcomingTrips.indexOf(trip)}"]`;
    setTrip(null);
  }

  return (
    <div ref={screen} className="explore-screen" role="region" aria-label="Interactive Safra app preview">
      <div className="explore-status" aria-hidden="true">
        <span>9:41</span>
        <div><i className="explore-signal" /><i className="explore-battery" /></div>
      </div>
      {page ? (
        <div className="phone-section phone-screen-enter" key={page.title} aria-label={page.title}>
          <div className="phone-section-title">
            {trip && (
              <button className="phone-back" type="button" onClick={closeTrip}>
                <ScreenIcon name="arrow" /> Explore
              </button>
            )}
            <strong>{page.title}</strong>
            <span>{page.lead}</span>
          </div>
          <div className="explore-feature-photo">
            <TripPhoto image={page.image} priority />
            <span className="explore-feature-label">{page.label}</span>
            <div className="explore-feature-heading"><strong>{page.heading}</strong></div>
          </div>
          <div className="phone-section-list">
            {page.rows.map(([icon, title, detail]) => (
              <div key={title}>
                <span className="phone-row-icon"><ScreenIcon name={icon} /></span>
                <span><strong>{title}</strong><small>{detail}</small></span>
              </div>
            ))}
          </div>
        </div>
      ) : <ExplorePage priority={priority} onTripSelect={openTrip} />}
      <div className="explore-nav" role="group" aria-label="Preview app screens">
        {navigation.map(({ icon, label }) => (
          <button key={label} type="button" aria-pressed={active === label} onClick={() => { setActive(label); setTrip(null); }}>
            <ScreenIcon name={icon} />
            {label}
          </button>
        ))}
      </div>
    </div>
  );
}
