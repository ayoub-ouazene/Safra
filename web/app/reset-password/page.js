import { apkPath } from "../../components/apk-path";

export const metadata = {
  title: "Reset your password in Safra",
  description: "Open the Safra Android app to reset your password.",
  referrer: "no-referrer",
  robots: { index: false, follow: false },
};

export default function PasswordRecoveryFallback() {
  return (
    <main className="recovery-fallback" aria-labelledby="recovery-title">
      <div className="recovery-content">
        <div className="brand">
          <span className="brand-symbol" aria-hidden="true" />
          <span>safra</span>
        </div>
        <h1 id="recovery-title">Reset your password in the Safra app</h1>
        <p>Download or update Safra on Android, then reopen the original recovery email and tap the reset link again.</p>
        <a className="button button-primary" href={apkPath} download="safra.apk">
          Download Safra for Android
        </a>
        <p>If your link has expired, open Safra and choose <strong>Forgot password?</strong> to request a fresh link.</p>
      </div>
    </main>
  );
}
