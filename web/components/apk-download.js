"use client";

import { useEffect, useState } from "react";
import { apkPath } from "./apk-path";
import { translate } from "../lib/site-i18n";

const apkTypes = new Set([
  "application/vnd.android.package-archive",
  "application/octet-stream",
  "application/zip",
  "application/x-zip-compressed",
]);

const statusText = {
  checking: "Checking APK availability…",
  ready: "Direct download for Android.",
  pending: "The Android APK is coming soon.",
  unavailable: "The download is unavailable right now. Try reloading the page.",
};

export default function ApkDownload({ locale = "en" }) {
  const t = (source) => translate(locale, source);
  const [status, setStatus] = useState("checking");

  useEffect(() => {
    let request;

    async function checkDownload() {
      request?.abort();
      const controller = new AbortController();
      request = controller;
      setStatus("checking");
      const timeout = window.setTimeout(() => controller.abort(), 5000);

      try {
        // Check the static asset's headers without downloading the file.
        const response = await fetch(apkPath, {
          method: "HEAD",
          cache: "no-store",
          signal: controller.signal,
        });
        if (request !== controller) return;
        const type = response.headers.get("Content-Type")?.split(";")[0].trim().toLowerCase();
        const attachment = response.headers.get("Content-Disposition") ?? "";
        const validType = apkTypes.has(type) || (!type && /\.apk\b/i.test(attachment));
        const hasContent = response.headers.get("Content-Length") !== "0";

        if (response.status === 200 && validType && hasContent) setStatus("ready");
        else if (response.status === 404 || (response.ok && !validType)) setStatus("pending");
        else setStatus("unavailable");
      } catch {
        if (request === controller) setStatus("unavailable");
      } finally {
        window.clearTimeout(timeout);
      }
    }

    function refreshAfterRestore(event) {
      if (event.persisted) checkDownload();
    }

    checkDownload();
    window.addEventListener("pageshow", refreshAfterRestore);
    return () => {
      window.removeEventListener("pageshow", refreshAfterRestore);
      const current = request;
      request = null;
      current?.abort();
    };
  }, []);

  const label = (
    <>
      <svg className="icon" aria-hidden="true"><use href="#icon-download" /></svg>
      {t("Download Android APK")}
    </>
  );

  return (
    <>
      {status === "ready" ? (
        <a className="button button-primary apk-link" href={apkPath} download="safra.apk">{label}</a>
      ) : (
        <button className="button button-primary apk-link" type="button" disabled>{label}</button>
      )}
      <p className="apk-status" role="status">{t(statusText[status])}</p>
    </>
  );
}
