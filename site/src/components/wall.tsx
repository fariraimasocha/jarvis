import { memo, useEffect, useState } from "react";
import { centreIn, clamp, ease, mmss, onScroll, progress, q, qa, reduce, watch } from "../lib/motion";
import { Pill } from "./ui";

const SAID = [
  "pick up the dry cleaning", "yes, let’s do it", "book the early train", "that’s a much better title",
  "ask Ruva about the lease", "two lemons and some thyme", "ship it on Thursday", "the blue one, not the grey one",
  "I’ll call you back in ten", "start with the dog", "try it without the cache", "thank them for the flowers",
  "move standup to half nine", "what if it’s simpler than that", "windows before the paint", "same time next week",
];
const PICS = ["dawn", "blue", "mint", "dusk", "ember", "night", "day"];

type Cell = { kind: "live" } | { kind: "said"; text: string } | { kind: "clip"; pic?: string; wave: number; time: string };

// The grid is sized to the window, so it is laid out in the browser. These two sizes match `.wall-grid` in the stylesheet.
function build(): Cell[][] {
  const h = clamp(innerWidth * 0.032, 36, 48), gap = clamp(innerWidth * 0.013, 12, 16);
  let nR = Math.ceil(Math.max(innerHeight, 700) / (h + gap)) + 3;
  nR += 1 - (nR % 2);
  let nC = Math.ceil(innerWidth / (h * 4.3)) + 3;
  nC += 1 - (nC % 2);
  const mr = nR >> 1, mc = nC >> 1, rows: Cell[][] = [];
  let s = 0;
  for (let r = 0; r < nR; r++) {
    const row: Cell[] = [];
    for (let c = 0; c < nC; c++) {
      const k = (r * 7 + c * 5 + ((r * c) % 3)) % 9;
      if (r === mr && c === mc) row.push({ kind: "live" });
      else if (k < 3) row.push({ kind: "said", text: SAID[(s++ * 7) % SAID.length] });
      else if (k < 5) row.push({ kind: "clip", pic: PICS[(r * 3 + c) % 7], wave: (r + c * 3) % 10, time: mmss(6 + ((r * 13 + c * 29) % 80)) });
      else row.push({ kind: "clip", wave: (r * 3 + c) % 10, time: mmss(4 + ((r * 31 + c * 17) % 70)) });
    }
    rows.push(row);
  }
  return rows;
}

/** The wall: starts on one live pill and pulls back to hundreds of things people said. */
export const Wall = memo(function Wall() {
  const [grid, setGrid] = useState<Cell[][] | null>(null);
  useEffect(() => setGrid((g) => g ?? build()), []);

  useEffect(() => {
    if (!grid) return;
    const wall = q("#wall"), box = q("#wall-grid"), live = q("#wall-pill"), copy = q(".wall-copy", wall);
    const near = watch(wall, "900px");
    near.cb = (yes) => {
      if (yes) qa("[data-im]", box).forEach((e) => { e.style.backgroundImage ||= `linear-gradient(rgba(12,18,40,.3),rgba(12,18,40,.3)),url(/assets/${e.dataset.im}-s.webp)`; });
    };
    if (reduce()) {
      wall.classList.add("still");
      return () => near.stop();
    }
    let x = 0, y = 0;
    const start = innerWidth < 700 ? 2.1 : 3;
    const update = () => {
      const top = wall.getBoundingClientRect().top;
      if (top > innerHeight * 1.2 || top < -wall.offsetHeight) return;
      const p = progress(wall), a = ease(clamp(p / 0.72)), b = ease(clamp((p - 0.6) / 0.3));
      box.style.transform = `translate(${-x}px,${(-y - innerHeight * 0.1 * a).toFixed(1)}px) scale(${(start + (1 - start) * a).toFixed(4)})`;
      copy.style.setProperty("--veil", clamp(b * 2).toFixed(3));
      copy.style.setProperty("--in", clamp((b - 0.4) / 0.6).toFixed(3));
    };
    const measure = () => {
      [x, y] = centreIn(live, box);
      box.style.transformOrigin = `${x}px ${y}px`;
      update();
    };
    const ac = new AbortController(), on = { signal: ac.signal };
    addEventListener("resize", measure, on);
    addEventListener("load", measure, on);
    measure();
    const off = onScroll(update);
    return () => { ac.abort(); off(); near.stop(); };
  }, [grid]);

  return (
    <section className="wall" id="wall">
      <div className="wall-pin">
        <div className="wall-grid" id="wall-grid" aria-hidden="true">
          {grid?.map((row, r) => (
            <div className="wr" key={r}>
              {row.map((c, i) =>
                c.kind === "live" ? (
                  <Pill key={i} id="wall-pill" state="listen" crisp="2.4" />
                ) : c.kind === "said" ? (
                  <div className="wc wc-t" key={i}>{c.text}</div>
                ) : (
                  <div className={c.pic ? "wc wc-p im" : "wc wc-p"} data-im={c.pic} key={i}>
                    <i />
                    <i className="sw" data-wv={c.wave} />
                    {c.time}
                  </div>
                ),
              )}
            </div>
          ))}
        </div>
        <div className="wall-copy">
          <h2 className="h2">
            Every thought, <span className="s">caught.</span>
          </h2>
          <p className="lead">Each one is saved in a history on your Mac. Search it, play it back, copy it again, or delete the lot.</p>
        </div>
      </div>
    </section>
  );
});
