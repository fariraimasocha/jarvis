// Small helpers shared by every animated section. Nothing here touches `window` until it is called,
// because these modules are also evaluated when the page is prerendered.
import type { CSSProperties } from "react";

export const q = <T extends Element = HTMLElement>(s: string, r: ParentNode = document) => r.querySelector(s) as T;
export const qa = <T extends Element = HTMLElement>(s: string, r: ParentNode = document) => [...r.querySelectorAll(s)] as T[];

const mq = (query: string) => typeof window !== "undefined" && window.matchMedia(query).matches;
let reduced: boolean | undefined, lite: boolean | undefined;
/** The visitor asked for less motion. */
export const reduce = () => (reduced ??= mq("(prefers-reduced-motion: reduce)"));
/** A phone or a touch screen: draw at a lower resolution and move less. */
export const light = () => (lite ??= mq("(max-width: 700px), (pointer: coarse)"));
export const hover = () => mq("(hover: hover)");

export const clamp = (v: number, a = 0, b = 1) => Math.min(b, Math.max(a, v));
export const ease = (t: number) => 1 - Math.pow(1 - t, 3);
export const mmss = (s: number) => `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, "0")}`;

/** CSS custom properties for a `style` prop. */
export const vars = (o: Record<string, string | number>) => o as CSSProperties;

// ───────── Is an element on (or near) the screen? One observer per margin, shared.
export type Watch = { on: boolean; cb?: (on: boolean) => void; stop: () => void };
const observers = new Map<string, { io: IntersectionObserver; seen: Map<Element, Set<Watch>> }>();

export function watch(el: Element, margin = "0px"): Watch {
  let o = observers.get(margin);
  if (!o) {
    const seen = new Map<Element, Set<Watch>>();
    const io = new IntersectionObserver(
      (es) => es.forEach((e) => seen.get(e.target)?.forEach((w) => { w.on = e.isIntersecting; w.cb?.(e.isIntersecting); })),
      { rootMargin: margin },
    );
    observers.set(margin, (o = { io, seen }));
  }
  const { io, seen } = o;
  const w: Watch = {
    on: false,
    stop() {
      const set = seen.get(el);
      if (!set) return;
      set.delete(w);
      if (!set.size) { seen.delete(el); io.unobserve(el); }
    },
  };
  const set = seen.get(el);
  if (set) { set.add(w); io.unobserve(el); } else seen.set(el, new Set([w]));
  io.observe(el); // a fresh observe always reports once, so a new watcher learns where things stand
  return w;
}

// ───────── A cancellable script. Its waits only count down while `gate()` is true, so demos hold still offscreen.
export type Wait = (ms: number) => Promise<void>;

export function script<A extends unknown[]>(gate: () => boolean, body: (wait: Wait, ...args: A) => unknown) {
  let turn = 0;
  const stop = () => { turn++; };
  const run = (...args: A) => {
    const mine = ++turn;
    const wait: Wait = (ms) => new Promise((done) => {
      let left = reduce() ? Math.min(ms, 40) : ms, last = performance.now();
      const tick = () => {
        if (mine !== turn) return;
        const now = performance.now();
        if (gate() && !document.hidden) left -= Math.min(now - last, 120);
        last = now;
        if (left <= 0) done(); else setTimeout(tick, Math.min(60, Math.max(8, left)));
      };
      setTimeout(tick, Math.min(60, left));
    });
    body(wait, ...args);
  };
  return { run, stop };
}

// ───────── Everything that follows the scroll position shares one listener and one frame.
const followers = new Set<() => void>();
let queued = false, bound = false;
const runAll = () => { queued = false; followers.forEach((f) => f()); };

export function onScroll(fn: () => void) {
  if (!bound) {
    bound = true;
    addEventListener("scroll", () => { if (!queued) { queued = true; requestAnimationFrame(runAll); } }, { passive: true });
    addEventListener("resize", runAll);
  }
  followers.add(fn);
  fn();
  return () => { followers.delete(fn); };
}

/** The centre of `el`, measured from the top left of `root`, ignoring transforms. */
export function centreIn(el: HTMLElement, root: HTMLElement): [number, number] {
  let x = el.offsetWidth / 2, y = el.offsetHeight / 2;
  for (let e: HTMLElement | null = el; e && e !== root; e = e.offsetParent as HTMLElement | null) { x += e.offsetLeft; y += e.offsetTop; }
  return [x, y];
}

/** How far through a pinned section the page has scrolled, from 0 to 1. */
export const progress = (sec: HTMLElement) => clamp(-sec.getBoundingClientRect().top / Math.max(1, sec.offsetHeight - innerHeight));
