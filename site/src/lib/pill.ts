// The pill. No microphone is used anywhere on this site: every pill is a drawing.
// The bar shape is the one the app uses for its own waveform preview.
import { clamp, light, mmss, q, reduce, watch, type Watch } from "./motion";

export type PillState = "idle" | "listen" | "busy" | "gone";

export interface PillCtl {
  el: HTMLElement;
  state: PillState;
  /** Seconds on the clock while listening. */
  t: number;
  /** When true the owner writes the clock itself. */
  hold: boolean;
  amp: number;
  set(state: PillState): void;
  text(s: string): void;
  draw(): void;
  destroy(): void;
}

export const level = (x: number) => {
  const word = Math.max(0, Math.sin(x * 0.19) + 0.35 * Math.sin(x * 0.07 + 1));
  return Math.min(1, word * (0.35 + 0.65 * Math.abs(Math.sin(x * 1.9) * Math.cos(x * 0.83))));
};

type Live = PillCtl & { vis: Watch; step: number };
const pills = new Set<Live>();
const byEl = new WeakMap<Element, PillCtl>();
let raf = 0, last = 0;

function frame(now: number) {
  const dt = Math.min(0.05, (now - last) / 1000);
  last = now;
  for (const p of pills) {
    if (!p.vis.on || p.state === "gone") continue;
    const live = p.state === "listen";
    if (live) { p.step += dt * 20; p.t += dt; if (!p.hold) p.text(mmss(p.t)); }
    const was = p.amp;
    p.amp += ((p.state === "idle" ? 0 : 1) - p.amp) * Math.min(1, dt * 9);
    if (live || Math.abs(p.amp - was) > 0.0005) p.draw();
  }
  raf = pills.size ? requestAnimationFrame(frame) : 0;
}

export function makePill(el: HTMLElement): PillCtl {
  const cv = q<HTMLCanvasElement>(".pill-wave", el), time = el.querySelector<HTMLElement>(".pill-time");
  const ctx = cv.getContext("2d")!;
  const crisp = +(el.dataset.crisp || 1);
  let w = 0, h = 0, k = 1, shown = "";

  const p: Live = {
    el,
    vis: watch(el, "80px"),
    state: (el.dataset.state as PillState) || "idle",
    t: 0,
    hold: false,
    amp: 0,
    step: Math.random() * 400,
    draw() {
      if (!w) return;
      const u = h / 26, bw = 3 * u, pitch = 5 * u, n = Math.ceil(w / pitch) + 1;
      const base = Math.floor(p.step), frac = p.step - base;
      ctx.setTransform(k, 0, 0, k, 0, 0);
      ctx.clearRect(0, 0, w, h);
      for (let i = -1; i < n; i++) {
        const x = w - bw - (i + frac) * pitch; // the newest bar enters on the right
        if (x < -bw) break;
        const l = level(base - i + 90) * p.amp;
        const bh = Math.max(bw, l * h);
        ctx.globalAlpha = Math.min(clamp((x + bw) / (pitch * 12) + 0.06), clamp((w - x) / (pitch * 1.4)));
        ctx.fillStyle = p.state === "listen" && l > 0.07 ? "#d5dae3" : "#4a5260";
        ctx.beginPath();
        ctx.roundRect(x, (h - bh) / 2, bw, bh, bw / 2);
        ctx.fill();
      }
    },
    set(state) {
      p.state = state;
      el.dataset.state = state;
      if (state === "listen") p.t = 0;
      p.text(state === "busy" ? "Transcribing" : mmss(state === "listen" ? 0 : p.t));
      if (reduce()) { p.amp = state === "idle" ? 0 : 1; p.draw(); }
    },
    text(s) {
      if (time && s !== shown) { shown = s; time.textContent = s; }
    },
    destroy() {
      ro.disconnect();
      p.vis.stop();
      pills.delete(p);
      byEl.delete(el);
    },
  };

  const ro = new ResizeObserver(() => {
    const cw = cv.offsetWidth, ch = cv.offsetHeight;
    if (!cw || !ch) return;
    // Pills inside a zoomed scene ask for extra pixels (`data-crisp`) so they stay sharp when scaled up.
    k = Math.min((window.devicePixelRatio || 1) * (light() ? Math.min(crisp, 2) : crisp), 3600 / cw);
    w = cw; h = ch;
    cv.width = Math.round(cw * k);
    cv.height = Math.round(ch * k);
    p.draw();
  });
  ro.observe(cv);

  if (reduce()) p.amp = p.state === "listen" ? 1 : 0;
  pills.add(p);
  byEl.set(el, p);
  if (!raf && !reduce()) { last = performance.now(); raf = requestAnimationFrame(frame); }
  return p;
}

/** The controller of the pill matching `selector`. Pills are made by `<Pill>` before their section's effect runs. */
export const pillOf = (selector: string) => byEl.get(q(selector))!;

/** Still waveforms for the decorative tiles, as small SVG pictures. */
export function stillWaves() {
  const out: string[] = [];
  for (let v = 0; v < 10; v++) {
    let r = "";
    for (let i = 0; i < 40; i++) {
      const bh = Math.max(3, level(i + 17 + v * 53) * 26), a = Math.min(1, (i + 2) / 11);
      r += `<rect x="${i * 5}" y="${((26 - bh) / 2).toFixed(1)}" width="3" height="${bh.toFixed(1)}" rx="1.5" opacity="${a.toFixed(2)}"/>`;
    }
    out.push(`url("data:image/svg+xml,${encodeURIComponent(`<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 198 26' fill='#e4e8ef'>${r}</svg>`)}")`);
  }
  return out;
}
