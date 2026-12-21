"use client";

export default function TripJoinLink({ href, intentHref, className, children }) {
  function openTrip(event) {
    if (/Android/i.test(navigator.userAgent)) {
      event.preventDefault();
      window.location.assign(intentHref);
    }
  }

  return <a className={className} href={href} onClick={openTrip}>{children}</a>;
}
