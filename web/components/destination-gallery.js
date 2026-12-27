"use client";

import { useState } from "react";

const places = ["constantine", "ghardaia", "ourit"];
const stories = {
  en: [
    ["Constantine", "Cross the ravine on the bridges of the old city."],
    ["Ghardaïa", "Watch the evening light settle on the rooftops of the M’Zab valley."],
    ["Tlemcen", "Follow the sound of water to the El Ourit falls."],
  ],
  fr: [
    ["Constantine", "Traversez les gorges sur les ponts de la vieille ville."],
    ["Ghardaïa", "Admirez la lumière du soir sur les toits de la vallée du M’Zab."],
    ["Tlemcen", "Suivez le bruit de l’eau jusqu’aux cascades d’El Ourit."],
  ],
  ar: [
    ["قسنطينة", "اعبر الوادي على جسور المدينة القديمة."],
    ["غرداية", "شاهد ضوء الغروب على أسطح البيوت في وادي مزاب."],
    ["تلمسان", "اتبع خرير المياه حتى تصل إلى شلالات الوريط."],
  ],
};

export default function DestinationGallery({ locale }) {
  const [current, setCurrent] = useState(0);
  return <div className="destinations">
    {stories[locale].map(([place, line], i) =>
      <button type="button" key={place} aria-expanded={current === i} onClick={() => setCurrent(i)}>
        <img src={"/demo/" + places[i] + ".webp"} alt="" loading="lazy" />
        <span className="place-index" dir="ltr">0{i + 1}</span>
        <span className="place-name">{place}</span>
        <span className="place-story" hidden={current !== i}>{line}</span>
      </button>
    )}
  </div>;
}
