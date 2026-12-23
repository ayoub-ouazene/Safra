import { fileURLToPath } from "node:url";
import { androidApks } from "./lib/android-apks.js";

/** @type {import('next').NextConfig} */
const nextConfig = {
  devIndicators: false,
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
