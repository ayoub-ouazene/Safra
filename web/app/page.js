import AppPreview from "../components/app-preview";
import ApkDownload from "../components/apk-download";
import ExploreScreen from "../components/explore-screen";
import SiteMotion from "../components/site-motion";
import sahara from "../public/assets/sahara.webp";
import saharaMobile from "../public/assets/sahara-small.webp";
import LanguageSwitcher from "../components/language-switcher";
import HomeTripPreview, { HomeTripPreviewFallback } from "../components/home-trip-preview";
import { Suspense } from "react";
import { getSiteLocale } from "../lib/site-locale";
import { siteMessages, translate } from "../lib/site-i18n";

export default async function Home() {
  const locale = await getSiteLocale();
  const t = (source) => translate(locale, source);
  const tripsText = siteMessages[locale].trips;
  return (
    <>
      <svg className="icon-library" xmlns="http://www.w3.org/2000/svg" aria-hidden="true">
        <symbol id="icon-download" viewBox="0 0 24 24"><path d="M12 3v12m-5-5 5 5 5-5M4 16v4a1 1 0 0 0 1 1h14a1 1 0 0 0 1-1v-4"/></symbol>
        <symbol id="icon-arrow" viewBox="0 0 24 24"><path d="M5 12h14m-6-6 6 6-6 6"/></symbol>
        <symbol id="icon-pin" viewBox="0 0 24 24"><path d="M20 10c0 5-8 11-8 11s-8-6-8-11a8 8 0 1 1 16 0Z"/><circle cx="12" cy="10" r="2.5"/></symbol>
        <symbol id="icon-compass" viewBox="0 0 24 24"><circle cx="12" cy="12" r="9"/><path d="m15.7 8.3-2 5.4-5.4 2 2-5.4 5.4-2Z"/></symbol>
        <symbol id="icon-ticket" viewBox="0 0 24 24"><path d="M4 6h16a1 1 0 0 1 1 1v3a2 2 0 1 0 0 4v3a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1v-3a2 2 0 1 0 0-4V7a1 1 0 0 1 1-1Zm11 0v2m0 3v2m0 3v2"/></symbol>
        <symbol id="icon-bell" viewBox="0 0 24 24"><path d="M18 9a6 6 0 1 0-12 0c0 7-3 7-3 9h18c0-2-3-2-3-9Zm-8 12h4"/></symbol>
        <symbol id="icon-plus" viewBox="0 0 24 24"><path d="M5 12h14M12 5v14"/></symbol>
        <symbol id="icon-language" viewBox="0 0 24 24"><circle cx="12" cy="12" r="9"/><ellipse cx="12" cy="12" rx="4" ry="9"/><path d="M3 12h18"/></symbol>
        <symbol id="icon-offline" viewBox="0 0 24 24"><path d="m3 3 18 18M2 9a17 17 0 0 1 4-2m4-1a17 17 0 0 1 12 3m-17 4a12 12 0 0 1 4-2m6 0a12 12 0 0 1 4 2M8 17a6 6 0 0 1 5-1m-1 5h.01"/></symbol>
        <symbol id="icon-search" viewBox="0 0 24 24"><circle cx="10.5" cy="10.5" r="5.5"/><path d="m15 15 5 5"/></symbol>
        <symbol id="icon-tune" viewBox="0 0 24 24"><path d="M4 7h5m4 0h7M4 17h10m4 0h2"/><circle cx="11" cy="7" r="2"/><circle cx="16" cy="17" r="2"/></symbol>
        <symbol id="icon-calendar" viewBox="0 0 24 24"><rect x="4" y="6" width="16" height="14" rx="2"/><path d="M8 4v4m8-4v4M4 11h16"/></symbol>
        <symbol id="icon-chevron" viewBox="0 0 24 24"><path d="m9 5 7 7-7 7"/></symbol>
        <symbol id="icon-user" viewBox="0 0 24 24"><circle cx="12" cy="8" r="3.5"/><path d="M5 20a7 7 0 0 1 14 0"/></symbol>
      </svg>
      <SiteMotion />
      <a className="skip-link" href="#content">{t("Skip to content")}</a>
      <div className="scroll-meter" aria-hidden="true" />
      <header className="site-header" id="site-header">
        <div className="shell header-inner">
          <a className="brand" href="#top" aria-label={t("Safra home")}>
            <span className="brand-symbol" aria-hidden="true" />
            <span>safra</span>
          </a>
          <nav className="header-nav" aria-label={t("Main navigation")}>
            <a href="/trips">{tripsText.departures}</a>
            <a href="#travelers">{t("Travelers")}</a>
            <a href="#agencies">{t("Agencies")}</a>
            <a href="#install">{t("Installation")}</a>
          </nav>
          <LanguageSwitcher locale={locale} />
          <a className="header-download" href="#download"><svg className="icon" aria-hidden="true"><use href="#icon-download"/></svg>{t("Get the app")}</a>
        </div>
      </header>

      <main id="content">
        <section className="hero" id="top" aria-labelledby="hero-title">
          <div className="hero-scenery" aria-hidden="true">
            <picture>
              <source media="(max-width: 48rem)" srcSet={saharaMobile.src} />
              <img className="hero-image" src={sahara.src} width={sahara.width} height={sahara.height} alt="" fetchPriority="high" />
            </picture>
            <div className="hero-shade" />
          </div>
          <div className="hero-atmosphere" aria-hidden="true"><span /><span /><span /></div>
          <div className="shell hero-grid">
            <div className="hero-copy">
              <p className="hero-kicker"><span className="hero-kicker-line" /> {t("A different way to discover Algeria")}</p>
              <h1 id="hero-title"><span>{t("Go beyond")}</span>{" "}<span className="hero-title-accent">{t("the familiar.")}</span></h1>
              <p className="hero-description">{t("From the quiet scale of the Sahara to the next place on your map, Safra brings organized trips into one clear journey.")}</p>
              <div className="hero-actions">
                <a className="button button-primary" href="#download" data-magnetic>{t("Get Safra for Android")} <svg className="icon" aria-hidden="true"><use href="#icon-download"/></svg></a>
                <a className="hero-link" href="#travelers">{t("App preview")} <svg className="icon" aria-hidden="true"><use href="#icon-arrow"/></svg></a>
              </div>
              <div className="hero-copy-foot"><span className="hero-foot-mark">01 / 03</span><span>Discover · request · go</span></div>
            </div>
            <figure className="hero-visual">
              <div className="hero-orbit" aria-hidden="true"><i /><i /></div>
              <div className="pointer-light" aria-hidden="true"></div>
              <div className="hero-route-card" aria-hidden="true"><span className="hero-card-label">{t("A world to explore")}</span><span className="hero-route-icon"><svg className="icon"><use href="#icon-compass" /></svg></span><strong>{t("Find your next")}<br />{t("departure.")}</strong><span className="hero-card-line"><i /> {t("From discovery to departure")}</span></div>
              <div className="device hero-device">
                <ExploreScreen priority locale={locale} />
              </div>
              <div className="hero-status-card" aria-hidden="true"><span className="hero-status-pulse" /><span><strong>{t("Your journey, in view")}</strong><small>{t("Trips · requests · updates")}</small></span></div>
              <figcaption className="hero-screen-caption">{t("Interactive app preview")} <svg className="icon" aria-hidden="true"><use href="#icon-arrow" /></svg></figcaption>
            </figure>
          </div>
          <div className="shell hero-bottom"><span className="hero-location"><svg className="icon" aria-hidden="true"><use href="#icon-pin"/></svg> {t("Algerian Sahara")}</span><span className="hero-bottom-note">{t("Made for the places that stay with you.")}</span><a href="#sahara" aria-label={t("Scroll to the Sahara story")}>{t("Scroll to explore")} <span aria-hidden="true">↓</span></a></div>
        </section>

        <section className="sahara-story" id="sahara" aria-labelledby="sahara-title">
          <div className="shell sahara-heading" data-reveal>
            <div><span className="section-index">01 / {t("The feeling")}</span><h2 id="sahara-title">{t("The journey starts")}<br /><em>{t("with a place.")}</em></h2></div>
            <p>{t("The Sahara changes your sense of distance. Light moves across the dunes, horizons seem endless, and every stop becomes part of the story. Safra is built for discovering the journeys that take you there—and for keeping the plans clear along the way.")}</p>
          </div>
          <div className="shell sahara-editorial" data-reveal>
            <div className="sahara-photo"><img src={sahara.src} width={sahara.width} height={sahara.height} alt={t("Golden dunes in the Algerian Sahara")} loading="lazy" /><span className="sahara-photo-label">{t("Algerian Sahara")} <span>↗</span></span><span className="sahara-photo-orbit" aria-hidden="true" /></div>
            <div className="sahara-notes">
              <span className="sahara-note-heading">{t("The experience / Beyond the postcard")}</span>
              <div><span>01</span><h3>{t("Open horizons")}</h3><p>{t("Space to slow down, look farther, and discover a different side of Algeria.")}</p></div>
              <div><span>02</span><h3>{t("Details that matter")}</h3><p>{t("Compare dates, departure points, prices, and available places before you request a seat.")}</p></div>
              <div><span>03</span><h3>{t("Stay connected")}</h3><p>{t("Follow your request and see agency announcements as your departure gets closer.")}</p></div>
            </div>
          </div>
        </section>

        <AppPreview locale={locale} />
        <Suspense fallback={<HomeTripPreviewFallback />}><HomeTripPreview locale={locale} /></Suspense>

        <section className="feature-chapter" aria-labelledby="features-title">
          <div className="shell feature-heading" data-reveal><span className="section-index">03 / {t("The details")}</span><h2 id="features-title">{t("A little more room")}<br />{t("for the")} <em>{t("good parts.")}</em></h2><p>{t("Safra keeps the practical steps close, so you can give more attention to the trip itself.")}</p></div>
          <div className="shell feature-grid">
            <article className="feature-card feature-card-wide" data-reveal><span className="feature-number">01 / {t("Discover")}</span><svg className="icon" aria-hidden="true"><use href="#icon-search" /></svg><h3>{t("Find the trip that feels right.")}</h3><p>{t("Browse organized trips and narrow the list by departure, destination, date, category, and budget.")}</p><span className="feature-graphic feature-graphic-search" aria-hidden="true"><i /><i /><i /></span></article>
            <article className="feature-card" data-reveal><span className="feature-number">02 / {t("Request")}</span><svg className="icon" aria-hidden="true"><use href="#icon-ticket" /></svg><h3>{t("Your place, requested.")}</h3><p>{t("Send a reservation request, complete the agency’s form, and add companions when the trip allows them.")}</p></article>
            <article className="feature-card" data-reveal><span className="feature-number">03 / {t("Follow")}</span><svg className="icon" aria-hidden="true"><use href="#icon-bell" /></svg><h3>{t("Know what happens next.")}</h3><p>{t("See request decisions, review your reservations, and read updates for confirmed trips.")}</p></article>
            <article className="feature-card feature-card-wide feature-card-agency" data-reveal><span className="feature-number">04 / {t("For agencies")}</span><svg className="icon" aria-hidden="true"><use href="#icon-compass" /></svg><h3>{t("Everything behind the journey.")}</h3><p>{t("Publish trips, shape registration forms, review requests, manage participants and waiting lists, and share announcements.")}</p><span className="feature-graphic feature-graphic-agency" aria-hidden="true"><i /><i /><i /></span></article>
          </div>
        </section>

        <section className="essentials" aria-labelledby="essentials-title">
          <div className="shell essentials-inner" data-reveal>
            <h2 id="essentials-title">{t("Ready for the road.")}</h2>
            <div><svg className="icon" aria-hidden="true"><use href="#icon-offline"/></svg><h3>{t("Read offline")}</h3><p>{t("Reopen previously synced trips, reservations, and announcements.")}</p></div>
            <div><svg className="icon" aria-hidden="true"><use href="#icon-bell"/></svg><h3>{t("Stay updated")}</h3><p>{t("See reservation decisions and agency announcements in your inbox.")}</p></div>
            <div><svg className="icon" aria-hidden="true"><use href="#icon-language"/></svg><h3>{t("Choose your language")}</h3><p>{t("Use the app in English, français, or")} <span lang="ar" dir="rtl">العربية</span>.</p></div>
          </div>
        </section>

        <section className="download shell" id="download" aria-labelledby="download-title">
          <div className="download-card" data-reveal>
            <div className="download-orbit" aria-hidden="true"></div>
            <span className="brand-symbol" aria-hidden="true" />
            <h2 id="download-title">{t("Take Safra")}<br />{t("with you.")}</h2>
            <ApkDownload locale={locale} />
          </div>
          <div className="install" id="install" data-reveal>
            <h2>{t("Install on Android")}</h2>
            <ol>
              <li>{t("Download")} <strong>safra.apk</strong> {t("on your Android phone.")}</li>
              <li>{t("Open the downloaded file. If Android prompts you, allow your browser or file manager to install it.")}</li>
              <li>{t("Tap")} <strong>{t("Install")}</strong>, {t("then open Safra and choose your account type.")}</li>
            </ol>
            <details>
              <summary>{t("Can I open the APK on an iPhone?")}<svg className="icon" aria-hidden="true"><use href="#icon-plus"/></svg></summary>
              <p>{t("APK files are for Android devices only.")}</p>
            </details>
          </div>
        </section>
      </main>

      <footer className="site-footer">
        <div className="shell footer-inner">
          <a className="brand" href="#top" aria-label={t("Safra home")}><span className="brand-symbol" aria-hidden="true" /><span>safra</span></a>
          <p>{t("Organized travel across Algeria.")}</p>
          <a className="footer-top" href="#top">{t("Back to top")} <svg className="icon" aria-hidden="true"><use href="#icon-arrow" /></svg></a>
        </div>
      </footer>
    </>
  );
}
