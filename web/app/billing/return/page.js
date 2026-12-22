import Link from "next/link";
import { getSiteLocale } from "../../../lib/site-locale";
import styles from "./billing-return.module.css";

const copy = {
  en: {
    title: "Return to Safra",
    body: "The checkout has closed. Open Safra to check your Pro status. The app verifies the payment directly with Chargily Pay.",
    open: "Open Safra",
    home: "Back to website",
  },
  fr: {
    title: "Retourner sur Safra",
    body: "Le paiement est terminé ou interrompu. Ouvrez Safra pour vérifier votre statut Pro. L'application vérifie le paiement directement auprès de Chargily Pay.",
    open: "Ouvrir Safra",
    home: "Retour au site",
  },
  ar: {
    title: "العودة إلى سفرة",
    body: "أُغلقت صفحة الدفع. افتح تطبيق سفرة للتحقق من حالة برو. يتحقق التطبيق من الدفع مباشرة لدى Chargily Pay.",
    open: "فتح سفرة",
    home: "العودة إلى الموقع",
  },
};

export default async function BillingReturnPage() {
  const locale = await getSiteLocale();
  const text = copy[locale] || copy.en;
  const host = "safra-travel-dz.vercel.app";
  const fallback = encodeURIComponent(`https://${host}/billing/return#open-in-safra`);
  const intent = `intent://${host}/billing/return#Intent;scheme=https;package=com.safra.app;S.browser_fallback_url=${fallback};end`;
  return (
    <main className={styles.page} dir={locale === "ar" ? "rtl" : "ltr"}>
      <div className={styles.glow} aria-hidden="true" />
      <header className={styles.header}>
        <Link href="/" className={styles.brand} aria-label="Safra">
          <img src="/assets/safra-mark.svg" alt="" width="48" height="31" />
          <span>safra</span>
        </Link>
        <span className={styles.headerLabel}>Safra Pro</span>
      </header>
      <section className={styles.card}>
        <div className={styles.symbol} aria-hidden="true">
          <svg viewBox="0 0 32 32" fill="none">
            <path d="M26 16H7m0 0 7-7m-7 7 7 7" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" />
          </svg>
        </div>
        <p className={styles.kicker}>Safra Pro</p>
        <h1>{text.title}</h1>
        <p className={styles.description}>{text.body}</p>
        <div className={styles.actions}>
          <a href={intent} className={styles.openButton}>
            <span>{text.open}</span>
            <span aria-hidden="true">↗</span>
          </a>
          <Link href="/" className={styles.homeLink}>{text.home}</Link>
        </div>
      </section>
      <div className={styles.bottomLine} aria-hidden="true" />
    </main>
  );
}
