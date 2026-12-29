import { memo, useEffect } from "react";
import { clamp, mmss, q, qa, reduce, watch } from "../lib/motion";
import { pillOf } from "../lib/pill";
import { Caret, Icon, Pill } from "./ui";

const TEXT =
  "I walked the new route this morning and it works. The bridge is open again, the shade lasts until about ten, and there’s a tap at the halfway point, so nobody needs to carry more than one bottle. I’d start at seven, finish by nine, and have breakfast at the place on the corner.";

/** The race: the same paragraph at 40 and 130 words a minute, shown three times faster. */
export const Race = memo(function Race() {
  useEffect(() => {
    const box = q("#race"), typed = q("[data-type] span", box), talk = q(".lane-j", box), again = q<HTMLButtonElement>("#race-again");
    const [t1, t2] = qa("[data-t]", box), [b1, b2] = qa(".lane-bar i", box);
    const P = pillOf("#race-pill");
    const n = TEXT.split(" ").length, typeS = (n / 40) * 60, talkS = (n / 130) * 60, X = 3, think = 3.6;

    if (reduce()) {
      typed.textContent = TEXT;
      t1.textContent = mmss(typeS);
      t2.textContent = mmss(talkS);
      b1.style.transform = b2.style.transform = "scaleX(1)";
      talk.classList.add("has");
      P.set("gone");
      again.hidden = true;
      return;
    }

    const vis = watch(box, "-140px");
    let t = 0, prev = 0, mode = "", raf = 0, began = false;
    P.hold = true; // this section writes the pill's clock itself, at three times real speed
    const step = (now: number) => {
      const dt = Math.min(0.1, (now - prev) / 1000);
      prev = now;
      if (vis.on && !document.hidden) t += dt * X;
      typed.textContent = TEXT.slice(0, Math.floor(clamp(t / typeS) * TEXT.length));
      t1.textContent = mmss(Math.min(t, typeS));
      b1.style.transform = `scaleX(${clamp(t / typeS)})`;
      t2.textContent = mmss(Math.min(t, talkS));
      b2.style.transform = `scaleX(${clamp(t / talkS)})`;
      const m = t < talkS ? "listen" : t < talkS + think ? "busy" : "gone";
      if (m !== mode) { mode = m; P.set(m); talk.classList.toggle("has", m === "gone"); }
      if (m === "listen") P.text(mmss(t));
      if (t < typeS) raf = requestAnimationFrame(step);
    };
    const start = () => { cancelAnimationFrame(raf); t = 0; mode = ""; prev = performance.now(); raf = requestAnimationFrame(step); };
    vis.cb = (yes) => { if (yes && !began) { began = true; start(); } };
    again.addEventListener("click", start);

    return () => { cancelAnimationFrame(raf); vis.stop(); again.removeEventListener("click", start); P.hold = false; };
  }, []);

  return (
    <section className="sec" id="speed">
      <div className="head reveal">
        <h2 className="h2">
          Same words. <span className="s">A third of the time.</span>
        </h2>
        <p className="lead">One paragraph, two ways to get it on the page. Most people type around 40 words a minute and talk at around 130.</p>
      </div>
      <div className="race wrap reveal flat" id="race">
        <div className="lane">
          <div className="lane-h">
            <b>Typing</b>
            <span>40 words a minute</span>
            <time data-t>0:00</time>
          </div>
          <p className="lane-p" data-type aria-hidden="true">
            <span />
            <Caret />
          </p>
          <div className="lane-bar"><i /></div>
        </div>
        <div className="lane lane-j">
          <div className="lane-h">
            <b>Talking</b>
            <span>130 words a minute</span>
            <time data-t>0:00</time>
          </div>
          <div className="lane-p" data-talk aria-hidden="true">
            <Pill id="race-pill" />
            <p className="land">{TEXT}</p>
          </div>
          <div className="lane-bar"><i /></div>
        </div>
        <div className="race-f">
          <span>Shown at three times real speed</span>
          <button className="btn btn-line btn-s" id="race-again">
            <Icon name="play" />
            Run it again
          </button>
        </div>
      </div>
    </section>
  );
});
