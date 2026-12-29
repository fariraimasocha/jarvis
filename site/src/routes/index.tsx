import { createFileRoute } from "@tanstack/react-router";
import { useEffect } from "react";
import { Agent, Chapters } from "../components/chapters";
import { Craft } from "../components/craft";
import { DownloadProvider } from "../components/download";
import { Finale, Footer } from "../components/finale";
import { Faq, Get, openQ } from "../components/get";
import { Hero } from "../components/hero";
import { Marquee } from "../components/marquee";
import { Nav } from "../components/nav";
import { Private } from "../components/private";
import { Race } from "../components/race";
import { Stage } from "../components/stage";
import { MacZoom, Statement } from "../components/statement";
import { Sprite } from "../components/ui";
import { Wall } from "../components/wall";
import { clamp, ease, light, onScroll, qa, reduce, watch } from "../lib/motion";
import { stillWaves } from "../lib/pill";

export const Route = createFileRoute("/")({ component: Home });

/** Count a number up from zero the first time it is seen. */
function count(el: HTMLElement) {
  if (reduce()) return;
  const to = Number(el.dataset.count), t0 = performance.now();
  const step = (now: number) => {
    const t = clamp((now - t0) / 1500);
    el.textContent = Math.round(to * ease(t)).toLocaleString("en-US");
    if (t < 1) requestAnimationFrame(step);
  };
  requestAnimationFrame(step);
}

function Home() {
  // Things that belong to the whole page rather than to one section.
  useEffect(() => {
    // The still waveforms on the decorative tiles are one small picture each, shared through CSS variables.
    stillWaves().forEach((w, i) => document.documentElement.style.setProperty(`--wv${i}`, w));

    // Sections fade in once, the first time they come into view.
    const io = new IntersectionObserver(
      (es) => es.forEach((e) => {
        if (!e.isIntersecting) return;
        io.unobserve(e.target);
        e.target.classList.add("seen");
        qa("[data-count]", e.target).forEach(count);
      }),
      { threshold: 0.08, rootMargin: "0px 0px -10% 0px" },
    );
    qa(".reveal:not(.seen),.stagger:not(.seen)").forEach((e) => io.observe(e));

    // A few pieces drift a little as the page scrolls past them.
    const drifters = reduce() ? [] : qa("[data-drift]").map((el) => ({ el, k: Number(el.dataset.drift), vis: watch(el, "160px") }));
    const off = onScroll(() => drifters.forEach((d) => {
      if (!d.vis.on) return;
      const r = d.el.parentElement!.getBoundingClientRect();
      const t = clamp((r.top + r.height / 2 - innerHeight / 2) / innerHeight, -1, 1);
      d.el.style.translate = `0 ${(t * (light() ? 14 : 36) * d.k).toFixed(1)}px`;
    }));

    // A link straight to a question opens it.
    if (location.hash.length > 1) openQ(location.hash.slice(1));

    return () => { io.disconnect(); off(); drifters.forEach((d) => d.vis.stop()); };
  }, []);

  return (
    <DownloadProvider>
      <Sprite />
      <a className="skip" href="#main">Skip to content</a>
      <Nav />
      <main id="main">
        <Hero />
        <Statement />
        <MacZoom />
        <Marquee />
        <Stage />
        <Wall />
        <Race />
        <section className="sec" id="how">
          <Chapters />
          <Agent />
        </section>
        <Private />
        <Craft />
        <Get />
        <Faq />
        <Finale />
      </main>
      <Footer />
    </DownloadProvider>
  );
}
