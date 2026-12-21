import "@fontsource-variable/geist";
import "@fontsource/ibm-plex-sans-arabic/400.css";
import "@fontsource/ibm-plex-sans-arabic/600.css";
import "@fontsource/ibm-plex-sans-arabic/700.css";
import "./globals.css";
import "./explore-screen.css";
import { getSiteLocale } from "../lib/site-locale";
import { translate } from "../lib/site-i18n";

export async function generateMetadata() {
  const locale = await getSiteLocale();
  return {
    metadataBase: new URL(process.env.SAFRA_PUBLIC_SITE_URL || "https://safra-travel-dz.vercel.app"),
    title: translate(locale, "Safra | Organized trips across Algeria"),
    description: translate(locale, "Discover organized trips across Algeria with Safra. Explore the traveler and agency app and get Safra for Android."),
    icons: { icon: { url: "/assets/safra-mark.svg", type: "image/svg+xml" } },
  };
}

export const viewport = {
  themeColor: "#151a14",
};

export default async function RootLayout({ children }) {
  const locale = await getSiteLocale();
  return <html lang={locale} dir={locale === "ar" ? "rtl" : "ltr"}><body>{children}</body></html>;
}
