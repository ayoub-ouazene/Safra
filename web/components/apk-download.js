import { androidApks } from "../lib/android-apks";
import { translate } from "../lib/site-i18n";

const [recommendedApk, ...otherApks] = androidApks;

export default function ApkDownload({ locale = "en", primaryClassName = "button button-primary" }) {
  const t = (source) => translate(locale, source);
  const size = new Intl.NumberFormat(locale, { numberingSystem: "latn", minimumFractionDigits: 2, maximumFractionDigits: 2 });
  const formatSize = (bytes) => `${size.format(bytes / 1024 ** 2)} ${t("MiB")}`;

  return (
    <div className="apk-downloads">
      <a className={`${primaryClassName} apk-primary`} href={recommendedApk.url}>
        <svg className="icon" viewBox="0 0 24 24" aria-hidden="true"><path d="M12 3v12m-5-5 5 5 5-5M4 16v4a1 1 0 0 0 1 1h14a1 1 0 0 0 1-1v-4" /></svg>
        <span>
          {t("Download Safra for Android")}
          <small className="apk-primary-details">
            <span><bdi dir="ltr">{recommendedApk.architecture}</bdi> · {t("Recommended")}</span>
            <bdi>{formatSize(recommendedApk.bytes)}</bdi>
          </small>
        </span>
      </a>
      <div className="apk-alternatives">
        <span>{t("Other Android downloads")}</span>
        <ul role="list">
          {otherApks.map(({ architecture, bytes, url }) => (
            <li key={architecture}>
              <a href={url}><bdi dir="ltr">{architecture}</bdi> · <bdi>{formatSize(bytes)}</bdi></a>
            </li>
          ))}
        </ul>
      </div>
    </div>
  );
}
