import Link from "next/link";
import { translate } from "../lib/site-i18n";
import { guideContent } from "../lib/guide-content";

export default function SiteFooter({ locale }) {
  const guide = guideContent[locale] || guideContent.en;
  const guideLabel = { en: "Guide", fr: "Guide", ar: "الدليل" }[locale] || "Guide";
  return <footer className="site-footer">
    <div className="shell footer-inner">
      <Link className="brand" href="/" aria-label={translate(locale, "Safra home")}><span className="brand-symbol" aria-hidden="true" /><span>safra</span></Link>
      <p>{translate(locale, "Organized travel across Algeria.")}</p>
      <nav className="footer-guide-links" aria-label={guide.footer}>
        <Link href={`/guide?lang=${locale}`}>{guideLabel}</Link>
        <Link href={`/guide?lang=${locale}#terms`}>{guide.terms}</Link>
        <Link href={`/guide?lang=${locale}#privacy`}>{guide.privacy}</Link>
      </nav>
      <a className="footer-top" href="#top" aria-label={translate(locale, "Back to top")}><span>{translate(locale, "Back to top")}</span> <svg className="icon" viewBox="0 0 24 24" aria-hidden="true"><path d="M5 12h14m-6-6 6 6-6 6" /></svg></a>
    </div>
  </footer>;
}
