import { Fragment, memo, useEffect } from "react";
import { centreIn, clamp, ease, light, onScroll, progress, q, qa, reduce } from "../lib/motion";
import { pillOf } from "../lib/pill";
import { Bar, Icon, Land, Pill } from "./ui";

const LINE = "You talk about three times faster than you type.".split(" ");

/** One sentence whose words light up as you scroll past it. */
export const Statement = memo(function Statement() {
  useEffect(() => {
    if (reduce()) return;
    const lit = q("#lit"), words = qa(".w", lit);
    return onScroll(() => {
      const r = lit.getBoundingClientRect();
      if (r.bottom < -200 || r.top > innerHeight + 200) return;
      const p = clamp((innerHeight * 0.86 - r.top) / (innerHeight * 0.36 + r.height * 0.5));
      words.forEach((w, i) => w.classList.toggle("lit", p * (words.length + 0.5) > i + 0.5));
    });
  }, []);

  return (
    <section className="say-big" aria-label="Why talk">
      <p className="big" id="lit">
        {LINE.map((w, i) => (
          <Fragment key={i}>
            <span className="w">{w}</span>{" "}
          </Fragment>
        ))}
        <span className="s">
          <span className="w">So</span> <span className="w">talk.</span>
        </span>
      </p>
    </section>
  );
});

/** The Mac: starts close on the pill, pulls back to the whole screen, and the text lands on the way out. */
export const MacZoom = memo(function MacZoom() {
  useEffect(() => {
    const desk = q("#desk"), mac = q("#mac"), mp = q("#mac-pill"), copy = q(".zoom-copy", desk);
    const M = pillOf("#mac-pill");
    if (reduce()) {
      desk.classList.add("still");
      mac.classList.add("has");
      return;
    }
    let s0 = 2, stage = "";
    const update = () => {
      const top = desk.getBoundingClientRect().top;
      if (top > innerHeight * 1.2 || top < -desk.offsetHeight) return;
      const p = progress(desk), a = ease(clamp(p / 0.7)), b = ease(clamp((p - 0.66) / 0.28));
      const s = (s0 + (1 - s0) * a) * (1 - 0.12 * b);
      // Flat on purpose: a perspective matrix makes browsers stretch a small bitmap.
      mac.style.transform = `translate3d(0,${(-8.5 * b).toFixed(2)}vh,0) scale(${s.toFixed(4)})`;
      const now = p < 0.36 ? "listen" : p < 0.56 ? "busy" : "gone";
      if (now !== stage) {
        stage = now;
        M.set(now);
        if (now === "listen") M.t = 12;
        mac.classList.toggle("has", now === "gone");
      }
      const pin = copy.offsetParent!.getBoundingClientRect(), under = mac.getBoundingClientRect().bottom - pin.top + 24;
      copy.style.top = `${Math.min(under, pin.height - copy.offsetHeight - 16).toFixed(0)}px`;
      copy.style.opacity = clamp((b - 0.3) / 0.6).toFixed(3);
      copy.style.transform = `translateY(${((1 - b) * 24).toFixed(1)}px)`;
    };
    const measure = () => {
      const [x, y] = centreIn(mp, mac);
      mac.style.transformOrigin = `${x.toFixed(1)}px ${y.toFixed(1)}px`;
      s0 = clamp((innerWidth * (innerWidth < 700 ? 1.02 : 0.8)) / mp.offsetWidth, 1.3, light() ? 2.6 : 4.2);
      update();
    };
    const ac = new AbortController(), on = { signal: ac.signal };
    addEventListener("resize", measure, on);
    addEventListener("load", measure, on);
    q("img", mac).addEventListener("load", measure, on);
    measure();
    const off = onScroll(update);
    return () => { ac.abort(); off(); };
  }, []);

  return (
    <section className="zoom" id="desk">
      <div className="zoom-pin">
        <div className="mac" id="mac" role="img" aria-label="A Mac with Jarvis listening at the bottom of the screen while an email is open">
          <div className="mac-lid">
            <div className="mac-screen">
              <img src="/assets/dusk.webp" alt="" width="2560" height="1600" />
              <div className="mac-bar">
                <Icon name="mark" />
                <b>Mail</b>
                <span>File</span>
                <span>Edit</span>
                <span>View</span>
                <span>Window</span>
                <span>Help</span>
                <em>Tue 9:41</em>
              </div>
              <div className="mac-win ui">
                <Bar title="New message" send />
                <div className="hw-row"><span>To</span>Team</div>
                <div className="hw-row"><span>Subject</span>Friday’s launch</div>
                <p className="hw-body">
                  <Land>
                    Morning, everyone. We’re ready for Friday. Ruva has the release notes, Tino is on support, and I’ll be around all day if anything looks off. Thank you for the push this week.
                  </Land>
                </p>
              </div>
              <Pill id="mac-pill" state="listen" crisp="3.4" time="0:12" />
            </div>
          </div>
          <div className="mac-base"><i /></div>
        </div>
        <div className="zoom-copy">
          <h2 className="h2">
            One small pill, <span className="s">then it’s gone.</span>
          </h2>
          <p className="lead">It listens while you talk, puts the words at your cursor, and gets out of the way. No window to open, nothing to copy across.</p>
        </div>
      </div>
    </section>
  );
});
