"use client";

import { useEffect, useState } from "react";
import ExploreScreen from "./explore-screen";
import agencyForms from "../public/assets/agency-forms.png";
import agencyPublish from "../public/assets/agency-publish.png";
import agencyReview from "../public/assets/agency-review.png";
import travelerFollow from "../public/assets/traveler-follow.png";
import travelerReserve from "../public/assets/traveler-reserve.png";
import { translate } from "../lib/site-i18n";

const roles = [
  {
    id: "travelers",
    label: "For travelers",
    steps: [
      { id: "traveler-explore", label: "Find a trip that fits", description: "Browse trips by departure, destination, date, category, and budget.", caption: "Explore trips" },
      { id: "traveler-reserve", label: "Request your seats", description: "Fill in the agency’s registration form and add companions when the trip allows it.", caption: "Trip registration", image: travelerReserve },
      { id: "traveler-follow", label: "Keep track before you go", description: "Follow each request’s status and read announcements for your confirmed trips.", caption: "My reservations", image: travelerFollow },
    ],
  },
  {
    id: "agencies",
    label: "For agencies",
    steps: [
      { id: "agency-publish", label: "Publish your expeditions", description: "Set dates, departure, price, and capacity, then add trip photos and publish.", caption: "Manage expeditions", image: agencyPublish },
      { id: "agency-forms", label: "Build a registration form", description: "Collect the information you need with questions for the booking or each participant.", caption: "Registration form builder", image: agencyForms },
      { id: "agency-review", label: "Review requests and manage seats", description: "Confirm, decline, or waitlist requests, manage participants, and send trip announcements.", caption: "Reservation requests", image: agencyReview },
    ],
  },
];

const travelerLinks = ["travelers", "request", "updates"];

export default function AppPreview({ locale = "en" }) {
  const t = (source) => translate(locale, source);
  const [activeRole, setActiveRole] = useState("travelers");
  const [steps, setSteps] = useState({ travelers: 0, agencies: 0 });

  useEffect(() => {
    function syncHash() {
      const hash = window.location.hash.slice(1);
      if (hash === "agencies") {
        setActiveRole("agencies");
        return;
      }
      const step = travelerLinks.indexOf(hash);
      if (step < 0) return;
      setActiveRole("travelers");
      setSteps((current) => ({ ...current, travelers: step }));
    }

    syncHash();
    window.addEventListener("hashchange", syncHash);
    return () => window.removeEventListener("hashchange", syncHash);
  }, []);

  function selectRole(role) {
    setActiveRole(role);
    window.history.replaceState(window.history.state, "", `#${role}`);
  }

  function navigateTabs(event, index) {
    const destinations = { ArrowLeft: 1 - index, ArrowRight: 1 - index, Home: 0, End: 1 };
    const nextRole = roles[destinations[event.key]];
    if (!nextRole) return;
    event.preventDefault();
    document.getElementById(`tab-${nextRole.id}`).focus();
    selectRole(nextRole.id);
  }

  return (
    <section className="showcase" aria-labelledby="showcase-title">
      <div className="shell">
        {[...travelerLinks, "agencies"].map((id) => (
          <span className="section-anchor" id={id} key={id} />
        ))}
        <div className="showcase-intro" data-reveal>
          <div><span className="section-index">02 / {t("Inside the app")}</span><h2 id="showcase-title">{t("A closer look")}<br />{t("at the journey.")}</h2></div>
          <p>{t("Switch between the traveler and agency views. Open each step to see how a trip moves from discovery to departure.")}</p>
        </div>
        <div className="roles" role="tablist" aria-label={t("Choose an app experience")}>
          {roles.map(({ id, label }, index) => (
            <button
              key={id}
              id={`tab-${id}`}
              type="button"
              role="tab"
              aria-controls={`panel-${id}`}
              aria-selected={activeRole === id}
              tabIndex={activeRole === id ? 0 : -1}
              onClick={() => selectRole(id)}
              onKeyDown={(event) => navigateTabs(event, index)}
            >
              {t(label)}
            </button>
          ))}
        </div>
        {roles.map((role) => {
          const { id, steps: roleSteps } = role;
          const selected = roleSteps[steps[id]];
          return (
            <div className="role-panel" id={`panel-${id}`} key={id} role="tabpanel" aria-labelledby={`tab-${id}`} hidden={activeRole !== id}>
              <div className="preview-steps">
                {roleSteps.map((step, index) => (
                  <div className="preview-step" key={step.id}>
                    <h3>
                      <button
                        type="button"
                        aria-expanded={step === selected}
                        aria-controls={`step-${step.id}`}
                        onClick={() => setSteps((current) => ({ ...current, [id]: index }))}
                      >
                        {t(step.label)}
                        <svg className="icon" aria-hidden="true"><use href="#icon-arrow" /></svg>
                      </button>
                    </h3>
                    <p id={`step-${step.id}`} hidden={step !== selected}>{t(step.description)}</p>
                  </div>
                ))}
              </div>
              <figure className={id === "agencies" ? "preview-stage agency-stage" : "preview-stage"}>
                <div className="stage-orbit" aria-hidden="true" />
                <div className="device stage-device">
                  {selected.image ? (
                    <img
                      className="stage-screen"
                      key={selected.id}
                      src={selected.image.src}
                      width={selected.image.width}
                      height={selected.image.height}
                      alt={`Safra · ${t(selected.caption)}`}
                      loading="lazy"
                      decoding="async"
                    />
                  ) : (
                    <ExploreScreen locale={locale} />
                  )}
                </div>
                <figcaption><span aria-live="polite">{t(selected.caption)}</span>{selected.image ? t("App preview") : t("Interactive preview")}</figcaption>
              </figure>
            </div>
          );
        })}
      </div>
    </section>
  );
}
