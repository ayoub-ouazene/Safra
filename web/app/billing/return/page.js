import Link from "next/link";
import { getSiteLocale } from "../../../lib/site-locale";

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
    <main style={{ minHeight: "100vh", display: "grid", placeItems: "center", padding: "24px", background: "#f7f8f5" }}>
      <section style={{ width: "min(100%, 480px)", padding: "40px 32px", borderRadius: "24px", background: "white", boxShadow: "0 14px 45px rgba(13,64,54,.10)", textAlign: "center" }}>
        <img src="/assets/safra-mark.svg" alt="Safra" width="72" height="72" style={{ margin: "0 auto 20px" }} />
        <h1 style={{ fontSize: "28px", marginBottom: "12px" }}>{text.title}</h1>
        <p style={{ lineHeight: 1.65, color: "#56625f", marginBottom: "28px" }}>{text.body}</p>
        <a href={intent} style={{ display: "block", background: "#147d6d", color: "white", borderRadius: "12px", padding: "15px 22px", fontWeight: 700, textDecoration: "none" }}>{text.open}</a>
        <Link href="/" style={{ display: "inline-block", marginTop: "20px", color: "#147d6d" }}>{text.home}</Link>
      </section>
    </main>
  );
}
