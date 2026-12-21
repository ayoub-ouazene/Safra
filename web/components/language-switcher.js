"use client";

import { useRouter } from "next/navigation";
import { siteLanguageCookie, supportedSiteLocales } from "../lib/site-i18n";

const labels = { en: "English", fr: "Français", ar: "العربية" };

export default function LanguageSwitcher({ locale }) {
  const router = useRouter();
  return <div className="language-switcher" role="group" aria-label="Website language">
    {supportedSiteLocales.map((language) => <button
      key={language} type="button" lang={language} dir={language === "ar" ? "rtl" : "ltr"}
      aria-label={labels[language]} aria-pressed={locale === language}
      className={locale === language ? "is-current" : ""}
      onClick={() => {
        document.cookie = `${siteLanguageCookie}=${language}; Path=/; Max-Age=31536000; SameSite=Lax`;
        document.documentElement.lang = language;
        document.documentElement.dir = language === "ar" ? "rtl" : "ltr";
        router.refresh();
      }}
    >{language.toUpperCase()}</button>)}
  </div>;
}
