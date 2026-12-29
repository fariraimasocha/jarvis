import { memo, useEffect } from "react";
import { q, qa, reduce, script, vars, watch, type Wait } from "../lib/motion";
import { pillOf } from "../lib/pill";
import { REPO } from "../lib/stars";
import { DownloadLink } from "./download";
import { Bar, Icon, KeyFace, Land, Pill, Tick } from "./ui";

// What the demo "hears" for each example, word by word.
const SHOTS = [
  { name: "An email", say: "hi priya thursday at ten works for me i'll send the deck over tonight so you can read it before we talk" },
  { name: "A message", say: "running ten minutes late grab us a table by the window and order me a coffee" },
  { name: "A prompt", say: "read the failing test first then fix the retry logic in the queue and leave the public api alone" },
  { name: "A note", say: "ideas for the garden move the lemon tree closer to the wall and plant basil along the path" },
];

export const Hero = memo(function Hero() {
  useEffect(() => {
    const box = q("#hs");
    const wins = qa(".hw", box), glows = qa(".hs-glow i", box), say = q("#hs-say"), key = q<HTMLButtonElement>("#hs-key");
    const dots = qa<HTMLButtonElement>("#hs-dots button"), name = q("#hs-name"), pause = q<HTMLButtonElement>("#hs-pause");
    const P = pillOf("#hs-pill"), vis = watch(box, "-60px");
    const ac = new AbortController(), on = { signal: ac.signal };
    let at = 0, paused = reduce(), mine = false, held = 0, finish = false;

    const show = (i: number) => {
      at = i;
      wins.forEach((w, j) => { w.classList.toggle("is-on", j === i); if (j === i) w.classList.remove("has"); });
      glows.forEach((g, j) => g.classList.toggle("is-on", j === i));
      dots.forEach((d, j) => d.setAttribute("aria-current", String(j === i)));
      name.textContent = SHOTS[i].name;
      say.className = "hs-say short";
      say.textContent = "";
    };
    const tap = async (wait: Wait) => { key.classList.add("down"); await wait(150); key.classList.remove("down"); };

    const s = script(() => vis.on && (!paused || mine), async (wait, i: number, first?: boolean) => {
      show(i); P.set("idle"); finish = false;
      if (reduce()) { wins[i].classList.add("has"); return; }
      if (!mine) { await wait(first ? 900 : 650); tap(wait); }
      P.set("listen");
      await wait(260);
      for (const w of SHOTS[i].say.split(" ")) {
        const e = document.createElement("span");
        e.textContent = w;
        say.append(e);
        // Centred until the line is full, then the oldest words slide out on the left.
        if (say.classList.contains("short") && say.scrollWidth > say.clientWidth - 4) say.className = "hs-say";
        await wait(finish ? 26 : 150 + w.length * 17);
      }
      if (mine) { for (let k = 0; k < 40 && !finish; k++) await wait(100); } else { await wait(420); tap(wait); }
      if (!finish) key.classList.remove("down");
      say.classList.add("sink"); P.set("busy");
      await wait(1150);
      P.set("idle"); wins[i].classList.add("has");
      await wait(mine ? 4600 : 3400);
      mine = false;
      if (paused) return;
      s.run((i + 1) % wins.length);
    });
    const go = (i: number, first?: boolean) => { key.classList.remove("down"); s.run(i, first); };

    // Try it: click or hold the key on the page, or press your own Right Option key.
    const down = () => {
      key.classList.add("down"); held = performance.now();
      if (P.state === "listen") { finish = true; mine = true; return; }
      const next = wins[at].classList.contains("has") ? (at + 1) % wins.length : at;
      mine = true; s.run(next);
    };
    const up = () => { if (!held) return; key.classList.remove("down"); if (performance.now() - held > 350) finish = true; held = 0; };

    key.addEventListener("pointerdown", (e) => { if (e.button) return; key.setPointerCapture?.(e.pointerId); down(); }, on);
    key.addEventListener("pointerup", up, on);
    key.addEventListener("pointercancel", up, on);
    key.addEventListener("contextmenu", (e) => e.preventDefault(), on);
    key.addEventListener("keydown", (e) => { if ((e.key === " " || e.key === "Enter") && !e.repeat) { e.preventDefault(); down(); } }, on);
    key.addEventListener("keyup", (e) => { if (e.key === " " || e.key === "Enter") up(); }, on);
    addEventListener("keydown", (e) => { if (e.code === "AltRight" && !e.repeat && vis.on) down(); }, on);
    addEventListener("keyup", (e) => { if (e.code === "AltRight") up(); }, on);
    dots.forEach((d, i) => d.addEventListener("click", () => { mine = false; go(i, true); }, on));

    pause.addEventListener("click", () => {
      paused = !paused; mine = false;
      pause.setAttribute("aria-pressed", String(paused));
      pause.setAttribute("aria-label", paused ? "Play the demo" : "Pause the demo");
      q<SVGUseElement>("use", pause).setAttribute("href", paused ? "#i-play" : "#i-pause");
      if (paused && P.state === "listen") P.set("idle");
      if (!paused) go(at);
    }, on);
    if (reduce()) pause.hidden = true;
    go(0, true);

    return () => { ac.abort(); s.stop(); vis.stop(); key.classList.remove("down"); };
  }, []);

  return (
    <section className="hero" id="top">
      <div className="hero-copy">
        <h1 className="display">
          <span className="in" style={vars({ "--d": ".05s" })}>Your voice,</span>{" "}
          <span className="in s" style={vars({ "--d": ".16s" })}>typed.</span>
        </h1>
        <p className="lead in" style={vars({ "--d": ".28s" })}>
          Tap a key, talk, and your words appear <b>wherever your cursor is</b>. Everything happens on your Mac, so <b>nothing you say ever leaves it</b>.
        </p>
        <div className="cta in" style={vars({ "--d": ".38s" })}>
          <DownloadLink className="btn btn-dark">
            <Icon name="down" />
            Download for Mac
          </DownloadLink>
          <a className="btn btn-line" href={REPO} target="_blank" rel="noopener">
            <Icon name="gh" />
            View the code
          </a>
        </div>
      </div>

      <div className="hs in" id="hs" style={vars({ "--d": ".5s" })}>
        <div className="hs-glow" aria-hidden="true">
          <i data-g="0" className="is-on" />
          <i data-g="1" />
          <i data-g="2" />
          <i data-g="3" />
        </div>
        <p className="hs-say" id="hs-say" aria-hidden="true" />
        <div className="hs-row">
          <button className="key" id="hs-key" aria-label="Try it: click or hold the Option key">
            <KeyFace />
          </button>
          <Pill id="hs-pill" className="pill-xl" />
        </div>
        <div className="hs-wins" aria-hidden="true">
          <article className="hw ui is-on" data-name={SHOTS[0].name}>
            <Bar title="New message" send />
            <div className="hw-row"><span>To</span>Priya</div>
            <div className="hw-row"><span>Subject</span>Thursday</div>
            <p className="hw-body">
              <Land>Hi Priya, Thursday at ten works for me. I’ll send the deck over tonight so you can read it before we talk.</Land>
            </p>
          </article>
          <article className="hw ui" data-name={SHOTS[1].name}>
            <Bar title="Tendai" />
            <div className="hw-chat"><span className="bub in-b">I’m here! Want me to get us a seat?</span></div>
            <div className="hw-compose">
              <p><Land>Running ten minutes late. Grab us a table by the window and order me a coffee?</Land></p>
              <em><Icon name="send" /></em>
            </div>
          </article>
          <article className="hw hw-dark" data-name={SHOTS[2].name}>
            <Bar title="agent · ~/code/queue" />
            <p className="hw-term">
              <small>What should we work on?</small>
              <span className="pr">›</span>{" "}
              <Land>Read the failing test first, then fix the retry logic in the queue. Leave the public API alone.</Land>
            </p>
          </article>
          <article className="hw ui hw-note" data-name={SHOTS[3].name}>
            <Bar title="Notes" />
            <p className="hw-body">
              <strong>Garden</strong>
              <Land>Ideas for the garden: move the lemon tree closer to the wall, and plant basil along the path.</Land>
            </p>
          </article>
        </div>
      </div>

      <div className="hs-foot in" style={vars({ "--d": ".6s" })}>
        <div className="dots" id="hs-dots" role="group" aria-label="Choose an example">
          {SHOTS.map((s, i) => (
            <button key={s.name} aria-label={s.name} aria-current={i === 0 ? "true" : "false"} />
          ))}
        </div>
        <span className="hs-name" id="hs-name" aria-live="off">An email</span>
        <button className="round" id="hs-pause" aria-label="Pause the demo" aria-pressed="false">
          <Icon name="pause" />
        </button>
      </div>
      <ul className="meta in" style={vars({ "--d": ".7s" })}>
        <Tick>Free and open source</Tick>
        <Tick>macOS 14.2 or later</Tick>
        <Tick>Apple silicon</Tick>
      </ul>
    </section>
  );
});
