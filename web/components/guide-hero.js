"use client";

import { useRef, useState } from "react";

const labels = {
  en: {
    start: "Find your starting point", read: "Read the guide", chapters: "Your next steps",
    routes: [
      { name: "Traveler", title: "A little clarity. A better journey.", body: "Find your trip, request your place, and arrive with everything you need.", links: ["travelers", "tickets", "changes"] },
      { name: "Agency", title: "Every detail, thoughtfully organized.", body: "From your first publication to the last shared memory. Get to know your workspace.", links: ["agencies", "pro", "terms"] },
      { name: "Your data", title: "Know what you share. Stay in control.", body: "Understand your information, your permissions, and the choices available to you.", links: ["privacy", "device-data", "your-choices"] },
    ],
  },
  fr: {
    start: "Trouvez votre point de départ", read: "Lire le guide", chapters: "Vos prochaines étapes",
    routes: [
      { name: "Voyageur", title: "L’esprit clair, le voyage en mieux.", body: "Trouvez votre voyage, demandez votre place et préparez votre départ sereinement.", links: ["travelers", "tickets", "changes"] },
      { name: "Agence", title: "Chaque détail a sa place.", body: "De la première publication aux derniers souvenirs partagés. Découvrez votre espace de travail.", links: ["agencies", "pro", "terms"] },
      { name: "Vos données", title: "Comprendre et garder la main.", body: "Vos informations, vos autorisations et vos choix : tout est expliqué ici.", links: ["privacy", "device-data", "your-choices"] },
    ],
  },
  ar: {
    start: "اختر نقطة البداية", read: "اقرأ الدليل", chapters: "خطواتك القادمة",
    routes: [
      { name: "مسافر", title: "وضوح أكثر، ورحلة أجمل.", body: "اكتشف رحلتك واطلب مكانك واستعد للانطلاق وأنت مطمئن.", links: ["travelers", "tickets", "changes"] },
      { name: "وكالة", title: "كل التفاصيل في مكانها.", body: "من أول منشور إلى آخر ذكرى مشتركة. تعرّف على مساحة عملك.", links: ["agencies", "pro", "terms"] },
      { name: "بياناتك", title: "افهم ما تشاركه، واختر بوضوح.", body: "تعرّف على معلوماتك وأذوناتك والخيارات المتاحة لك.", links: ["privacy", "device-data", "your-choices"] },
    ],
  },
};

export default function GuideHero({ locale, title, eyebrow, intro, updated, sections }) {
  const [selected, setSelected] = useState(0);
  const scene = useRef(null);
  const copy = labels[locale] || labels.en;
  const route = copy.routes[selected];

  function move(event) {
    if (!window.matchMedia("(hover: hover) and (pointer: fine) and (prefers-reduced-motion: no-preference)").matches) return;
    const bounds = event.currentTarget.getBoundingClientRect();
    const x = (event.clientX - bounds.left) / bounds.width - .5;
    const y = (event.clientY - bounds.top) / bounds.height - .5;
    scene.current.style.setProperty("--guide-x", `${x * 14}px`);
    scene.current.style.setProperty("--guide-y", `${y * 10}px`);
  }

  function reset() {
    scene.current.style.setProperty("--guide-x", "0px");
    scene.current.style.setProperty("--guide-y", "0px");
  }

  function keyNavigate(event) {
    const rtl = locale === "ar";
    let next;
    if (event.key === "Home") next = 0;
    if (event.key === "End") next = 2;
    if (event.key === "ArrowRight") next = (selected + (rtl ? 2 : 1)) % 3;
    if (event.key === "ArrowLeft") next = (selected + (rtl ? 1 : 2)) % 3;
    if (next === undefined) return;
    event.preventDefault();
    setSelected(next);
    event.currentTarget.querySelectorAll('[role="tab"]')[next].focus();
  }

  return <section ref={scene} className="guide-hero" aria-labelledby="guide-title" onPointerMove={move} onPointerLeave={reset}>
    <div className="guide-landscape" aria-hidden="true">
      {/* A dedicated coastal illustration keeps the landing page’s Sahara unique. */}
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img src="/assets/guide-coast.webp" alt="" fetchPriority="high" />
    </div>
    <div className="guide-hero-shade" aria-hidden="true" />
    <div className="guide-hero-grain" aria-hidden="true" />
    <div className="shell guide-hero-grid">
      <div className="guide-hero-copy">
        <p className="guide-eyebrow"><span />{eyebrow}</p>
        <h1 id="guide-title">{title.split(" ").map((word, i) => <span key={i} style={{ "--word": i }}>{word}{" "}</span>)}</h1>
        <p className="guide-intro">{intro}</p>
        <a className="guide-read-link" href="#guide-content">{copy.read}<span aria-hidden="true">↓</span></a>
      </div>
      <div className="guide-path-card">
        <div className="guide-card-heading"><span className="brand-symbol" aria-hidden="true" /><span>{copy.start}</span><span aria-hidden="true">↗</span></div>
        <div className="guide-path-tabs" role="tablist" aria-label={copy.start} onKeyDown={keyNavigate}>
          {copy.routes.map((item, i) => <button key={item.name} role="tab" id={`guide-tab-${i}`} aria-selected={selected === i} aria-controls="guide-path-panel" tabIndex={selected === i ? 0 : -1} onClick={() => setSelected(i)}>{item.name}</button>)}
        </div>
        <div className="guide-path-panel" id="guide-path-panel" role="tabpanel" aria-labelledby={`guide-tab-${selected}`} tabIndex={0}>
          <div key={selected} className="guide-path-content">
            <h2>{route.title}</h2><p>{route.body}</p>
            <nav aria-label={copy.chapters}>{route.links.map((id, i) => <a key={id} href={`#${id}`}><small aria-hidden="true">0{i + 1}</small><span>{sections[id]}</span><span aria-hidden="true">↗</span></a>)}</nav>
          </div>
        </div>
        <div className="guide-card-bottom"><span>SAFRA</span><span aria-hidden="true">{String(selected + 1).padStart(2, "0")} / 03</span></div>
      </div>
      <div className="guide-hero-bottom"><span>{updated}</span><span aria-hidden="true">ALGÉRIE · الجزائر</span></div>
    </div>
  </section>;
}
