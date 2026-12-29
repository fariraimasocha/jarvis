import { memo, useEffect } from "react";
import { q, qa, reduce, script, vars, watch } from "../lib/motion";
import { pillOf } from "../lib/pill";
import { Bar, Caret, Icon, KeyFace, Pill, Tick } from "./ui";

const pic = (name: string) => vars({ "--pic": `url(/assets/${name}-s.webp)` });

const DICT = [
  ["cloud code", "Claude Code"],
  ["my sequel", "MySQL"],
  ["far eye rye", "Farirai"],
  ["pie torch", "PyTorch"],
];
const BARS = [46, 62, 38, 84, 57, 22, 96];

/** Three features, each with a small working model of itself. */
export const Chapters = memo(function Chapters() {
  // Tap or hold: the key and the pill act out whichever mode is chosen.
  useEffect(() => {
    const box = q("#tap"), key = q("#tap-key"), btns = qa<HTMLButtonElement>("button", box);
    const P = pillOf("#tap-pill"), vis = watch(box);
    const ac = new AbortController();
    const down = () => key.classList.add("down"), up = () => key.classList.remove("down");
    const s = script(() => vis.on, async (wait) => {
      const hold = box.dataset.mode === "hold";
      up();
      P.set(reduce() ? "listen" : "gone");
      if (reduce()) return;
      await wait(800); down(); P.set("listen");
      if (hold) { await wait(3000); up(); } else { await wait(170); up(); await wait(2700); down(); await wait(170); up(); }
      P.set("busy"); await wait(1150); P.set("gone"); await wait(700);
      s.run();
    });
    btns.forEach((b) => b.addEventListener("click", () => {
      box.dataset.mode = b.dataset.m;
      btns.forEach((o) => o.setAttribute("aria-pressed", String(o === b)));
      s.run();
    }, { signal: ac.signal }));
    s.run();
    return () => { ac.abort(); s.stop(); vis.stop(); up(); };
  }, []);

  // Dictionary: the misheard words are swapped for the right ones, over and over.
  useEffect(() => {
    const el = q("#swap");
    if (reduce()) { el.classList.add("on"); return; }
    const vis = watch(el);
    const s = script(() => vis.on, async (wait) => {
      el.classList.remove("on");
      await wait(1500);
      el.classList.add("on");
      await wait(3600);
      s.run();
    });
    s.run();
    return () => { s.stop(); vis.stop(); };
  }, []);

  return (
    <div className="wrap chaps">
      <article className="chap">
        <div className="comp reveal flat" data-drift="1" style={pic("dawn")}>
          <div className="tap" id="tap" data-mode="tap">
            <Pill id="tap-pill" />
            <div className="key key-l" id="tap-key" aria-hidden="true">
              <KeyFace />
            </div>
            <div className="seg" role="group" aria-label="How the key works">
              <button aria-pressed="true" data-m="tap">Tap</button>
              <button aria-pressed="false" data-m="hold">Hold</button>
              <i />
            </div>
          </div>
        </div>
        <div className="chap-c reveal">
          <span className="label">The key</span>
          <h3 className="h2 h2-s">
            Tap it. <span className="s">Or hold it.</span>
          </h3>
          <p>
            Tap Right Option to start and tap again to stop, or hold it down while you talk and let go when you’re done. Jarvis works out which one you meant. Prefer another key? Pick Left Option or Right Command.
          </p>
        </div>
      </article>

      <article className="chap flip">
        <div className="comp reveal flat" data-drift="1" style={pic("mint")}>
          <div className="dict j" aria-hidden="true">
            <div className="dict-line">
              <span>I built it with</span>{" "}
              <span className="swap" id="swap">
                <s>cloud code</s>
                <b>Claude Code</b>
              </span>
            </div>
            <div className="dict-h">
              <span>Jarvis hears</span>
              <span>Write instead</span>
            </div>
            {DICT.map(([heard, write], i) => (
              <div className={i ? "dict-r" : "dict-r is-on"} key={heard}>
                <span>{heard}</span>
                <Icon name="arrow" />
                <b>{write}</b>
              </div>
            ))}
          </div>
        </div>
        <div className="chap-c reveal">
          <span className="label">Dictionary</span>
          <h3 className="h2 h2-s">
            Teach it <span className="s">your words.</span>
          </h3>
          <p>Names, products, the project only your team talks about. If Jarvis gets a word wrong, tell it once what to write instead and it gets it right from then on.</p>
        </div>
      </article>

      <article className="chap">
        <div className="comp reveal flat" data-drift="1" style={pic("blue")}>
          <div className="home j" id="home" aria-hidden="true">
            <div className="home-c">
              <div><b data-count="4218">4,218</b><span>Words this week</span></div>
              <div><b data-count="134">134</b><span>Words a minute</span></div>
              <div><b data-count="74">74</b><span>Minutes saved</span></div>
            </div>
            <div className="home-g">
              <span>Words per day</span>
              <div className="bars">
                {BARS.map((h, i) => (
                  <i key={i} className={i === BARS.length - 1 ? "on" : undefined} style={vars({ "--h": `${h}%` })} />
                ))}
              </div>
              <div className="days">
                {[..."WTFSSMT"].map((d, i) => (
                  <i key={i}>{d}</i>
                ))}
              </div>
            </div>
          </div>
        </div>
        <div className="chap-c reveal">
          <span className="label">Home</span>
          <h3 className="h2 h2-s">
            See what <span className="s">you saved.</span>
          </h3>
          <p>How many words you spoke this week, how fast you talk, which apps you dictate into, and the minutes you didn’t spend typing. The numbers are for you, and they stay on your Mac.</p>
        </div>
      </article>
    </div>
  );
});

/** For developers: a terminal where the prompts are spoken. */
export const Agent = memo(function Agent() {
  useEffect(() => {
    const box = q("#agent"), lines = qa("[data-l]", box), P = pillOf("#term-pill");
    if (reduce()) { box.classList.add("has"); P.set("gone"); return; }
    const vis = watch(q("#term"));
    const s = script(() => vis.on, async (wait) => {
      box.classList.remove("has");
      lines.forEach((l, i) => l.classList.toggle("hide", i > 0));
      await wait(700); P.set("listen"); await wait(2300); P.set("busy"); await wait(900);
      P.set("gone"); box.classList.add("has"); await wait(1500);
      lines[1].classList.remove("hide"); await wait(1500);
      lines[2].classList.remove("hide"); await wait(1400);
      lines[3].classList.remove("hide"); await wait(1100);
      P.set("listen"); await wait(1900); P.set("busy"); await wait(800); P.set("gone");
      lines[4].classList.remove("hide"); await wait(5200);
      s.run();
    });
    P.set("gone");
    s.run();
    return () => { s.stop(); vis.stop(); };
  }, []);

  return (
    <div className="agent wrap reveal flat" id="agent">
      <div className="agent-c">
        <span className="label">For developers</span>
        <h3 className="h2 h2-s">
          Talk to <span className="s">your agent.</span>
        </h3>
        <p>A good prompt has the background, the edge cases and the thing you tried yesterday. That’s a lot to type and easy to say. Jarvis pastes into any terminal or editor.</p>
        <ul>
          <Tick>Works in the terminal, over SSH too</Tick>
          <Tick>Your clipboard is put back afterwards</Tick>
          <Tick>Dictionary for package and project names</Tick>
        </ul>
      </div>
      <div className="term" id="term" aria-hidden="true">
        <Bar title="agent" />
        <div className="term-b">
          <p className="g">Ready. What should we work on?</p>
          <p data-l>
            <em>›</em>{" "}
            <span className="land">Uploads fail on slow connections. I think the timeout is per request, not per chunk. Check that first, and tell me before you change the default.</span>
            <Caret />
          </p>
          <p data-l className="g">Reading upload.ts, client.ts</p>
          <p data-l>You’re right. The timer starts once per request, so a large file always runs out of time on a slow line.</p>
          <p data-l className="g">Nothing changed yet. Move the timer into the chunk loop?</p>
          <p data-l>
            <em>›</em> <span>Yes, and add a test for it.</span>
          </p>
        </div>
        <Pill id="term-pill" state="listen" />
      </div>
    </div>
  );
});
