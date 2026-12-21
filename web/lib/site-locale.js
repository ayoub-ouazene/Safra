import { cookies, headers } from "next/headers";
import { normalizeSiteLocale, siteLanguageCookie } from "./site-i18n";

export async function getSiteLocale() {
  const saved = normalizeSiteLocale((await cookies()).get(siteLanguageCookie)?.value);
  if (saved) return saved;
  const preferred = (await headers()).get("accept-language") || "";
  for (const entry of preferred.split(",")) {
    const locale = normalizeSiteLocale(entry.trim().split(";")[0]);
    if (locale) return locale;
  }
  return "en";
}
