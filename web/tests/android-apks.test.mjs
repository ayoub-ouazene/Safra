import assert from "node:assert/strict";
import { access, readFile } from "node:fs/promises";
import { test } from "node:test";
import { androidApks } from "../lib/android-apks.js";
import { translate } from "../lib/site-i18n.js";
import nextConfig from "../next.config.mjs";

test("Android downloads list Build 4 assets and sizes with ARM64 first", () => {
  const release = "https://github.com/ayoub-ouazene/Safra/releases/download/android-build-4";
  assert.deepEqual(androidApks.map(({ architecture, bytes, url }) => ({
    architecture, size: (bytes / 1024 ** 2).toFixed(2), url,
  })), [
    { architecture: "ARM64", size: "96.37", url: `${release}/app-arm64-v8a-release.apk` },
    { architecture: "ARM32", size: "78.34", url: `${release}/app-armeabi-v7a-release.apk` },
    { architecture: "x86-64", size: "109.06", url: `${release}/app-x86_64-release.apk` },
  ]);
});

test("the old APK path redirects to ARM64 and the website no longer bundles the file", async () => {
  assert.deepEqual((await nextConfig.redirects()).find(({ source }) => source === "/downloads/safra.apk"), {
    source: "/downloads/safra.apk", destination: androidApks[0].url, permanent: false,
  });
  await assert.rejects(access(new URL("../public/downloads/safra.apk", import.meta.url)), { code: "ENOENT" });
});

test("the home page uses localized download links without a client availability check", async () => {
  const [home, picker] = await Promise.all([
    readFile(new URL("../app/page.js", import.meta.url), "utf8"),
    readFile(new URL("../components/apk-download.js", import.meta.url), "utf8"),
  ]);
  assert.match(home, /<ApkDownload locale=\{locale\} \/>/);
  assert.doesNotMatch(picker, /"use client"|\bfetch\b|\bHEAD\b|\bdisabled\b/);
  assert.match(picker, /href=\{recommendedApk.url\}/);
  assert.match(picker, /href=\{url\}/);
  for (const source of ["Download Safra for Android", "Recommended", "Other Android downloads", "MiB", "Download the APK that matches your Android device."]) {
    for (const locale of ["fr", "ar"]) {
      assert.notEqual(translate(locale, source), source);
    }
  }
});
