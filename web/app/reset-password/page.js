import { apkPath } from "../../components/apk-path";
import LanguageSwitcher from "../../components/language-switcher";
import { getSiteLocale } from "../../lib/site-locale";
import { translate } from "../../lib/site-i18n";

export async function generateMetadata() {
  const locale = await getSiteLocale();
  return {
    title: translate(locale, "Reset your password in Safra"),
    description: translate(locale, "Open the Safra Android app to reset your password."),
    referrer: "no-referrer",
    robots: { index: false, follow: false },
  };
}

export default async function PasswordRecoveryFallback() {
  const locale = await getSiteLocale();
  const t = (source) => translate(locale, source);
  return (
    <main className="recovery-fallback" aria-labelledby="recovery-title">
      <div className="recovery-content">
        <div className="brand">
          <span className="brand-symbol" aria-hidden="true" />
          <span>safra</span>
        </div>
        <LanguageSwitcher locale={locale} />
        <h1 id="recovery-title">{t("Reset your password in the Safra app")}</h1>
        <p>{t("Download or update Safra on Android, then reopen the original recovery email and tap the reset link again.")}</p>
        <a className="button button-primary" href={apkPath} download="safra.apk">
          {t("Download Safra for Android")}
        </a>
        <p>{t("If your link has expired, open Safra and choose")} <strong>{t("Forgot password?")}</strong> {t("to request a fresh link.")}</p>
      </div>
    </main>
  );
}
