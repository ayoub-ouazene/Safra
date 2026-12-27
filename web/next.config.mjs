import { fileURLToPath } from "node:url";
import { androidApks } from "./lib/android-apks.js";

/** @type {import('next').NextConfig} */
const nextConfig = {
  devIndicators: false,
  headers() {
    return [{
      source: "/demo/:path*",
      headers: [{ key: "Cache-Control", value: "public, max-age=86400, s-maxage=604800" }],
    }];
  },
  redirects() {
    return [{
      source: "/downloads/safra.apk",
      destination: androidApks[0].url,
      permanent: false,
    }];
  },
  turbopack: {
    root: fileURLToPath(new URL(".", import.meta.url)),
  },
};

export default nextConfig;
