"use client";

import { useEffect } from "react";

export default function SiteMotion() {
  useEffect(() => {
    const motion = window.matchMedia("(prefers-reduced-motion: no-preference)");
    const pointer = window.matchMedia("(hover: hover) and (pointer: fine)");
    const hero = document.querySelector(".hero");
    const header = document.querySelector(".site-header");
    const art = hero.querySelector(".hero-visual");
    const scenery = hero.querySelector(".hero-scenery");
    const storyPhoto = document.querySelector(".sahara-photo");
    const meter = document.querySelector(".scroll-meter");
    const events = new AbortController();

    function listen(target, name, handler, options) {
      target.addEventListener(name, handler, { ...options, signal: events.signal });
    }

    document.documentElement.dataset.enhanced = "";

    const photo = hero.querySelector(".hero-image");
    if (motion.matches) {
      hero.classList.add("is-entering");
      const resolvePhoto = () => scenery.classList.add("is-resolved");
      if (photo.complete && photo.naturalWidth) resolvePhoto();
      else listen(photo, "load", resolvePhoto, { once: true });
    }

    let scrollFrame = 0;
    let lastScroll = Math.max(0, window.scrollY);
    let directionStart = lastScroll;
    let scrollingDown = false;

    function updateScroll() {
      scrollFrame = 0;
      const scroll = Math.max(0, window.scrollY);
      const scrollRange = document.documentElement.scrollHeight - window.innerHeight;
      meter.style.setProperty("--scroll-progress", scrollRange > 0 ? Math.min(1, scroll / scrollRange) : 0);
      if (scroll !== lastScroll && (scroll > lastScroll) !== scrollingDown) {
        scrollingDown = scroll > lastScroll;
        directionStart = lastScroll;
      }
      const pastHeader = scroll > header.offsetHeight;
      header.classList.toggle("is-scrolled", pastHeader);
      if (!pastHeader || (!scrollingDown && directionStart - scroll > 9)) {
        header.classList.remove("is-away");
      } else if (scrollingDown && scroll - directionStart > 18) {
        header.classList.add("is-away");
      }
      if (motion.matches && scroll <= hero.offsetHeight) {
        hero.style.setProperty("--scene-offset", `${Math.min(scroll * .13, 46)}px`);
        hero.style.setProperty("--device-offset", `${Math.min(scroll * .055, 26)}px`);
        hero.style.setProperty("--route-offset", `${Math.min(scroll * -.09, 0)}px`);
        hero.style.setProperty("--status-offset", `${Math.min(scroll * .07, 35)}px`);
        hero.style.setProperty("--atmosphere-y", `${Math.min(scroll * -.06, 0)}px`);
      }
      if (motion.matches) {
        if (storyPhoto) {
          const distance = storyPhoto.getBoundingClientRect().top - window.innerHeight / 2;
          if (Math.abs(distance) < window.innerHeight * 1.5) storyPhoto.style.setProperty("--sahara-photo-y", `${Math.max(-24, Math.min(24, distance * -.035))}px`);
        }
      }
      lastScroll = scroll;
    }

    function requestScrollUpdate() {
      if (!scrollFrame) scrollFrame = window.requestAnimationFrame(updateScroll);
    }

    updateScroll();
    listen(window, "scroll", requestScrollUpdate, { passive: true });
    listen(window, "resize", requestScrollUpdate);
    listen(motion, "change", () => {
      hero.style.removeProperty("--scene-offset");
      hero.style.removeProperty("--device-offset");
      hero.style.removeProperty("--route-offset");
      hero.style.removeProperty("--status-offset");
      hero.style.removeProperty("--atmosphere-y");
      storyPhoto?.style.removeProperty("--sahara-photo-y");
      resetPointer();
    });

    // Reveal only as elements enter the viewport, so content stays readable without scripting.
    const revealObserver = new IntersectionObserver((entries, observer) => {
      for (const { target, isIntersecting } of entries) {
        if (!isIntersecting) continue;
        observer.unobserve(target);
        if (motion.matches) {
          target.animate([{ opacity: .5, transform: "translateY(16px)" }, { opacity: 1, transform: "none" }], {
            duration: 620,
            easing: "cubic-bezier(.22, 1, .36, 1)",
          });
        }
      }
    }, { threshold: .16 });

    for (const item of document.querySelectorAll("[data-reveal]")) revealObserver.observe(item);

    const sceneObserver = new IntersectionObserver(([entry]) => {
      hero.classList.toggle("is-offscreen", !entry.isIntersecting);
    });
    sceneObserver.observe(hero);

    let pointerFrame = 0;
    let x = 0;
    let y = 0;
    let targetX = 0;
    let targetY = 0;

    function updatePointer() {
      x += (targetX - x) * .19;
      y += (targetY - y) * .19;
      const moving = Math.abs(targetX - x) + Math.abs(targetY - y) > .002;
      if (!moving) {
        x = targetX;
        y = targetY;
      }
      art.style.setProperty("--tilt-x", `${-y * 8}deg`);
      art.style.setProperty("--tilt-y", `${x * 12}deg`);
      art.style.setProperty("--light-x", `${x * 250}px`);
      art.style.setProperty("--light-y", `${y * 230}px`);
      hero.style.setProperty("--atmosphere-x", `${x * 32}px`);
      pointerFrame = moving ? window.requestAnimationFrame(updatePointer) : 0;
    }

    function resetPointer() {
      targetX = 0;
      targetY = 0;
      if (motion.matches) {
        if (!pointerFrame) pointerFrame = window.requestAnimationFrame(updatePointer);
      } else {
        window.cancelAnimationFrame(pointerFrame);
        pointerFrame = 0;
        x = 0;
        y = 0;
        updatePointer();
      }
    }

    listen(hero, "pointermove", (event) => {
      if (!motion.matches || !pointer.matches || event.pointerType === "touch") return;
      const bounds = hero.getBoundingClientRect();
      targetX = (event.clientX - bounds.left) / bounds.width - .5;
      targetY = (event.clientY - bounds.top) / bounds.height - .5;
      if (!pointerFrame) pointerFrame = window.requestAnimationFrame(updatePointer);
    });
    listen(hero, "pointerleave", resetPointer);

    for (const link of document.querySelectorAll("[data-magnetic]")) {
      listen(link, "pointermove", (event) => {
        if (!motion.matches || !pointer.matches || event.pointerType === "touch") return;
        const bounds = link.getBoundingClientRect();
        link.style.setProperty("--magnet-x", `${(event.clientX - bounds.left - bounds.width / 2) * .1}px`);
        link.style.setProperty("--magnet-y", `${(event.clientY - bounds.top - bounds.height / 2) * .18}px`);
      });
      listen(link, "pointerleave", () => {
        link.style.removeProperty("--magnet-x");
        link.style.removeProperty("--magnet-y");
      });
    }

    return () => {
      events.abort();
      revealObserver.disconnect();
      sceneObserver.disconnect();
      window.cancelAnimationFrame(scrollFrame);
      window.cancelAnimationFrame(pointerFrame);
      delete document.documentElement.dataset.enhanced;
    };
  }, []);

  return null;
}
