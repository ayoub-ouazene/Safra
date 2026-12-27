"use client";

import { useEffect, useRef, useState } from "react";
import { demoCopy } from "../lib/demo-copy";
import { translate } from "../lib/site-i18n";
import "./app-preview.css";

const roles = ["travelers", "agencies"];
const links = { travelers: 0, request: 10, updates: 15, agencies: 0 };
const chapterLength = 5;
const clock = seconds => "0:" + String(Math.floor(seconds)).padStart(2, "0");

function Icon({ name }) {
  return <svg className="icon" viewBox="0 0 24 24" aria-hidden="true">
    {name === "play" ? <path d="M7 4.5v15L20 12Z" fill="currentColor"/>
      : name === "pause" ? <path d="M8 5v14m8-14v14" strokeWidth="4"/>
      : name === "expand" ? <path d="M8 4H4v4m12-4h4v4M4 16v4h4m8 0h4v-4"/>
      : name === "agency" ? <path d="M3 7h18v13H3zM8 7V4h8v3M3 12h18m-10 0v2h2v-2"/>
      : <use href={"#icon-" + name}/>}
  </svg>;
}

export default function AppPreview({ locale = "en" }) {
  const t = text => translate(locale, text);
  const copy = demoCopy[locale];
  const [role, setRole] = useState("travelers");
  const [time, setTime] = useState(0);
  const [playing, setPlaying] = useState(false);
  const [error, setError] = useState(false);
  const video = useRef(null);
  const manual = useRef(null);
  const chapters = copy[role];
  const duration = chapters.length * chapterLength;
  const active = Math.min(chapters.length - 1, Math.floor(time / chapterLength));

  function seek(seconds) {
    const film = video.current;
    if (!film.readyState) film.preload = "auto";
    film.currentTime = seconds;
    setTime(seconds);
  }

  function play() {
    video.current.play().catch(() => {
      // Autoplay can be blocked. The play control remains available.
    });
  }

  function toggle() {
    manual.current = video.current.paused;
    if (manual.current) play();
    else video.current.pause();
  }

  useEffect(() => {
    function sync() {
      const key = window.location.hash.slice(1);
      if (!Object.hasOwn(links, key)) return;
      const next = key === "agencies" ? key : "travelers";
      if (video.current.dataset.role === next && video.current.readyState) seek(links[key]);
      setRole(next);
    }
    sync();
    window.addEventListener("hashchange", sync);
    return () => window.removeEventListener("hashchange", sync);
  }, []);

  useEffect(() => {
    const film = video.current;
    const hash = window.location.hash.slice(1);
    if (role === "travelers" && (hash === "request" || hash === "updates")) seek(links[hash]);
    const motion = window.matchMedia("(prefers-reduced-motion: reduce)");
    let visible = false;
    function update() {
      const autoplay = !motion.matches && !navigator.connection?.saveData;
      if (visible && !document.hidden && (manual.current ?? autoplay)) play();
      else film.pause();
    }
    function onMotionChange() {
      manual.current = null;
      update();
    }
    // Let the browser buffer the selected film shortly before the player scrolls into view.
    const warmup = new IntersectionObserver(([entry]) => {
      if (!entry.isIntersecting) return;
      if (!motion.matches && !navigator.connection?.saveData && !document.hidden && manual.current !== false) {
        film.preload = "auto";
      }
      warmup.disconnect();
    }, { rootMargin: "96px 0px" });
    warmup.observe(film);
    const observer = new IntersectionObserver(([entry]) => {
      visible = entry.intersectionRatio >= 0.35;
      update();
    }, { threshold: [0, 0.35] });
    function fullscreen() {
      film.controls = document.fullscreenElement === film;
    }
    observer.observe(film);
    document.addEventListener("fullscreenchange", fullscreen);
    motion.addEventListener("change", onMotionChange);
    document.addEventListener("visibilitychange", update);
    setError(false);
    setPlaying(false);
    setTime(film.currentTime);
    return () => {
      warmup.disconnect();
      observer.disconnect();
      document.removeEventListener("fullscreenchange", fullscreen);
      motion.removeEventListener("change", onMotionChange);
      document.removeEventListener("visibilitychange", update);
      film.pause();
    };
  }, [role]);

  function switchTo(id) {
    setRole(id);
    window.history.replaceState(window.history.state, "", "#" + id);
  }

  function navigate(event, index) {
    const dest = { ArrowLeft: 1-index, ArrowRight: 1-index, Home: 0, End: 1 };
    const id = roles[dest[event.key]];
    if (!id) return;
    event.preventDefault();
    document.getElementById("tab-" + id).focus();
    switchTo(id);
  }

  function expand() {
    const film = video.current;
    if (film.requestFullscreen && document.fullscreenEnabled) {
      film.requestFullscreen().catch(() => film.webkitEnterFullscreen?.());
    } else if (film.webkitEnterFullscreen) film.webkitEnterFullscreen();
    else window.open(film.src, "_blank", "noopener");
  }

  return (
    <section className="tour" aria-labelledby="tour-title" data-role={role}>
      {Object.keys(links).map(id => <span className="tour-anchor" id={id} key={id} />)}
      <div className="shell tour-grid">
        <div className="tour-intro">
          <span className="section-index">01 / {t("Inside the app")}</span>
          <h2 id="tour-title">{copy.title}</h2>
          <div className="tour-tabs" role="tablist" aria-label={t("Choose an app experience")}>
            {roles.map((id, i) => (
              <button key={id} id={"tab-" + id} type="button" role="tab" aria-controls="tour-panel"
                aria-selected={role === id} tabIndex={role === id ? 0 : -1}
                onClick={() => switchTo(id)} onKeyDown={event => navigate(event, i)}>
                <Icon name={i ? "agency" : "compass"}/>
                {t(i ? "For agencies" : "For travelers")}
              </button>
            ))}
          </div>
        </div>
        <div id="tour-panel" role="tabpanel" aria-labelledby={"tab-" + role}>
          <div className="tour-steps">
            {chapters.map(([title, body], i) => (
              <button type="button" key={role+i} aria-current={i === active ? "step" : undefined}
                onClick={() => seek(i * chapterLength)}>
                <span className="tour-num" dir="ltr">0{i + 1}</span>
                <span><strong>{title}</strong><span className="tour-detail">{body}</span></span>
                <span className="tour-stamp" dir="ltr">{clock(i * chapterLength)}</span>
              </button>
            ))}
          </div>
          <div className="tour-stage">
            <img key={role} className="tour-land" loading="lazy" fetchPriority="low" alt=""
              src={role === "travelers" ? "/demo/kabylie.webp" : "/demo/hoggar.webp"} />
            <div className="tour-device">
              <video key={role} ref={video} data-role={role} width="648" height="1286" muted playsInline loop
                preload="none" src={"/demo/" + role + ".mp4"} poster={"/demo/" + role + ".webp"}
                aria-label={copy.title + " · " + t(role === "travelers" ? "For travelers" : "For agencies")}
                onTimeUpdate={e => setTime(e.currentTarget.currentTime)}
                onPlay={() => setPlaying(true)} onPause={() => setPlaying(false)}
                onError={() => setError(true)} onClick={toggle} />
              {error && <button type="button" className="tour-retry" onClick={() => {
                setError(false);
                video.current.load();
                play();
              }}>{copy.retry}</button>}
            </div>
            <div className="tour-bar" dir="ltr">
              <button type="button" onClick={toggle} aria-label={playing ? copy.pause : copy.play}>
                <Icon name={playing ? "pause" : "play"}/>
              </button>
              <span>{clock(time)}</span>
              <input type="range" min="0" max={duration} step="0.1" value={time} aria-label={copy.seek}
                style={{ "--played": time / duration * 100 + "%" }} onChange={e => seek(+e.target.value)} />
              <span>{clock(duration)}</span>
              <button type="button" onClick={expand} aria-label={copy.expand}><Icon name="expand"/></button>
            </div>
          </div>
          <div className="tour-mobile">
            <div>
              <button type="button" aria-label={copy.previous} onClick={() => seek((active + chapters.length - 1) % chapters.length * chapterLength)}><Icon name="chevron"/></button>
              <strong>{chapters[active][0]}</strong>
              <button type="button" aria-label={copy.next} onClick={() => seek((active + 1) % chapters.length * chapterLength)}><Icon name="chevron"/></button>
            </div>
            <p>{chapters[active][1]}</p>
          </div>
          <p className="tour-sample">{copy.sample}</p>
        </div>
      </div>
    </section>
  );
}
