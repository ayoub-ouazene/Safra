import Link from "next/link";
import { translate } from "../lib/site-i18n";

export default function SiteFooter({ locale }) {
  return <footer className="site-footer">
    <div className="shell footer-inner">
      <Link className="brand" href="/" aria-label={translate(locale, "Safra home")}><span className="brand-symbol" aria-hidden="true" /><span>safra</span></Link>
      <p>{translate(locale, "Organized travel across Algeria.")}</p>
      <a className="footer-top" href="#top">{translate(locale, "Back to top")} <svg className="icon" viewBox="0 0 24 24" aria-hidden="true"><path d="M5 12h14m-6-6 6 6-6 6" /></svg></a>
    </div>
  </footer>;
}
