import "@fontsource-variable/geist";
import "./globals.css";
import "./explore-screen.css";

export const metadata = {
  metadataBase: new URL(process.env.SAFRA_PUBLIC_SITE_URL || "https://safra-travel-dz.vercel.app"),
  title: "Safra | Organized trips across Algeria",
  description: "Discover organized trips across Algeria with Safra. Explore the traveler and agency app and get Safra for Android.",
  icons: { icon: { url: "/assets/safra-mark.svg", type: "image/svg+xml" } },
};

export const viewport = {
  themeColor: "#151a14",
};

export default function RootLayout({ children }) {
  return <html lang="en"><body>{children}</body></html>;
}
