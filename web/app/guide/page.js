import Link from "next/link";
import SiteHeader from "../../components/site-header";
import SiteFooter from "../../components/site-footer";
import GuideHero from "../../components/guide-hero";
import { guideContent, supportEmail } from "../../lib/guide-content";
import { getSiteLocale } from "../../lib/site-locale";
import { normalizeSiteLocale } from "../../lib/site-i18n";
import "./guide.css";

async function pageLocale(searchParams) {
  const query = await searchParams;
  return normalizeSiteLocale(query?.lang) || await getSiteLocale();
}

export async function generateMetadata({ searchParams }) {
  const locale = await pageLocale(searchParams);
  const copy = guideContent[locale];
  return { title: `${copy.footer} | Safra`, description: copy.intro, alternates: { canonical: "/guide" } };
}

export default async function GuidePage({ searchParams }) {
  const locale = await pageLocale(searchParams);
  const copy = guideContent[locale];
  return <div className="guide-site" lang={locale} dir={locale === "ar" ? "rtl" : "ltr"}>
    <a className="skip-link" href="#guide-content">{copy.skip}</a>
    <SiteHeader locale={locale} solid activeTrips={false} />
    <main id="top">
      <GuideHero locale={locale} title={copy.title} eyebrow={copy.eyebrow} intro={copy.intro} updated={copy.updated} sections={Object.fromEntries(copy.sections.map((section) => [section.id, section.nav]))} />
      <div className="guide-paper" id="guide-content">
        <div className="guide-layout shell">
          <aside className="guide-index"><nav aria-label={copy.contents}><p>{copy.contents}</p><ol>{copy.sections.map((section, i) => <li key={section.id}><a href={`#${section.id}`}><span aria-hidden="true">{String(i + 1).padStart(2, "0")}</span>{section.nav}</a></li>)}</ol></nav></aside>
          <div className="guide-chapters">
            {copy.sections.map((section, i) => <section className="guide-chapter" key={section.id} id={section.id} aria-labelledby={`${section.id}-title`}>
              <p className="guide-chapter-number" aria-hidden="true">{String(i + 1).padStart(2, "0")} / SAFRA</p>
              <h2 id={`${section.id}-title`}>{section.title}</h2>
              <div className="guide-entries">{section.items.map(([title, body]) => <article key={title}><h3>{title}</h3><p>{body}</p></article>)}</div>
            </section>)}
          </div>
        </div>
      </div>
      <section className="guide-contact shell" id="support" aria-labelledby="guide-contact-title">
        <div><p className="guide-eyebrow">SAFRA / {copy.sections.at(-1).nav}</p><h2 id="guide-contact-title">{copy.contact}</h2><p>{copy.contactBody}</p></div>
        <div className="guide-contact-links"><a href={`mailto:${supportEmail}`} className="guide-email"><span>{copy.emailLabel}</span><strong dir="ltr">{supportEmail}</strong><span aria-hidden="true">↗</span></a><Link href="/trips">{copy.explore} <span aria-hidden="true">→</span></Link></div>
      </section>
    </main>
    <SiteFooter locale={locale} />
  </div>;
}
