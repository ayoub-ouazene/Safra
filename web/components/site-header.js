import Link from "next/link";
import LanguageSwitcher from "./language-switcher";
import { siteMessages, translate } from "../lib/site-i18n";

export default function SiteHeader({ locale, solid = false, activeTrips = solid }) {
  return <header className={`site-header${solid ? " site-header-solid" : ""}`} id="site-header">
    <div className="shell header-inner">
      <Link className="brand" href="/" aria-label={translate(locale, "Safra home")}><span className="brand-symbol" aria-hidden="true" /><span>safra</span></Link>
      <nav className="header-nav" aria-label={translate(locale, "Main navigation")}>
        {!solid && <>
          <a className="demo-nav" href="#travelers">{translate(locale, "For travelers")}</a>
          <a className="demo-nav" href="#agencies">{translate(locale, "For agencies")}</a>
        </>}
        <Link href="/trips" aria-current={activeTrips ? "page" : undefined}>{siteMessages[locale].trips.tripsLabel}</Link>
      </nav>
      <LanguageSwitcher locale={locale} />
    </div>
  </header>;
}
