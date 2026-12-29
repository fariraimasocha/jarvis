import { memo, useEffect } from "react";
import { hover, q, qa, reduce, script, vars, watch } from "../lib/motion";
import { pillOf } from "../lib/pill";
import { Bar, Icon, Land, Pill } from "./ui";

// Seven apps: the wallpaper behind each, its name, a line about it, and what Jarvis "hears".
const APPS = [
  { w: "dawn", name: "Mail", tag: "Replies that used to wait until tonight", heard: "hi maya the venue confirmed for the twelfth they need final numbers by monday so could you…" },
  { w: "day", name: "Team chat", tag: "Say it once, get back to work", heard: "the build is green again it was a stale cache on the runner i've added a step that clears it…" },
  { w: "night", name: "Coding agent", tag: "Longer prompts, better answers", heard: "the settings page loses the shortcut when you switch windows find out why before you change anything…" },
  { w: "mint", name: "Notes", tag: "Catch it before it goes", heard: "call the plumber about the kitchen tap book the car in for a service buy stamps…" },
  { w: "dusk", name: "Writing", tag: "First drafts at the speed you think", heard: "the road out of town is quiet at that hour and the only sound is the kettle on the seat beside me…" },
  { w: "ember", name: "Browser", tag: "Ask the whole question", heard: "what's the quietest week to visit victoria falls and how early should i book a place…" },
  { w: "blue", name: "Code review", tag: "Kind, complete review comments", heard: "this reads really well one thing if the file is missing we return an empty list and the caller can't tell…" },
];

export const Stage = memo(function Stage() {
  useEffect(() => {
    const box = q("#stage"), inn = q(".stage-in", box), scs = qa(".sc", box), heard = q("#st-heard");
    const picks = q("#picks"), btns = qa<HTMLButtonElement>("button", picks), nm = q(".stage-name");
    const no = q("#st-no"), name = q("#st-name"), tag = q("#st-tag");
    const P = pillOf("#st-pill"), vis = watch(box, "-120px"), near = watch(box, "900px");
    const ac = new AbortController(), on = { signal: ac.signal };
    let auto = !reduce();

    // The wallpapers are only fetched when the stage is getting close.
    const small = innerWidth < 700 ? "-s" : "";
    near.cb = (yes) => { if (yes) scs.forEach((s, i) => { s.style.backgroundImage ||= `url(/assets/${APPS[i].w}${small}.webp)`; }); };

    const time = (i: number) => 700 + APPS[i].heard.split(" ").length * 165 + 350 + 950 + 3400;
    const run = script(() => vis.on, async (wait, i: number, first?: boolean) => {
      const sc = scs[i], app = APPS[i];
      scs.forEach((s, j) => s.classList.toggle("is-on", j === i));
      sc.classList.remove("has");
      btns.forEach((b, j) => b.setAttribute("aria-pressed", String(j === i)));
      picks.style.setProperty("--dur", `${time(i)}ms`);
      no.textContent = `${i + 1} of ${scs.length}`;
      name.textContent = app.name;
      tag.textContent = app.tag;
      if (!first) { nm.classList.remove("swap"); void nm.offsetWidth; nm.classList.add("swap"); }
      if (reduce()) { heard.textContent = app.heard; sc.classList.add("has"); P.set("gone"); return; }
      const words = app.heard.split(" ").map((w) => {
        const e = document.createElement("span");
        e.textContent = w;
        e.style.cssText = "opacity:.18;transition:opacity .4s";
        return e;
      });
      heard.replaceChildren(...words.flatMap((e, j) => (j ? [" ", e] : [e])));
      P.set("gone");
      await wait(700); P.set("listen");
      for (const e of words) { e.style.opacity = "1"; await wait(165); }
      await wait(350); P.set("busy");
      await wait(950); P.set("gone"); sc.classList.add("has");
      await wait(3400);
      if (auto) run.run((i + 1) % scs.length);
    });

    btns.forEach((b, i) => b.addEventListener("click", () => { auto = false; picks.classList.remove("auto"); run.run(i); }, on));
    picks.classList.toggle("auto", auto);
    picks.classList.toggle("wait", auto);
    vis.cb = (yes) => picks.classList.toggle("wait", !yes);
    run.run(0, true);

    // The stage leans a little towards the pointer.
    if (hover() && !reduce()) {
      box.addEventListener("pointermove", (e) => {
        const r = box.getBoundingClientRect(), x = ((e.clientX - r.left) / r.width) * 2 - 1, y = ((e.clientY - r.top) / r.height) * 2 - 1;
        inn.style.setProperty("--ty", `${(x * 2.2).toFixed(2)}deg`);
        inn.style.setProperty("--tx", `${(-y * 1.6).toFixed(2)}deg`);
        inn.style.setProperty("--px", x.toFixed(3));
        inn.style.setProperty("--py", y.toFixed(3));
      }, on);
      box.addEventListener("pointerleave", () => ["--tx", "--ty", "--px", "--py"].forEach((v) => inn.style.removeProperty(v)), on);
    }

    return () => { ac.abort(); run.stop(); vis.stop(); near.stop(); };
  }, []);

  return (
    <section className="sec" id="anywhere">
      <div className="head reveal">
        <h2 className="h2">
          Any app. <span className="s">One key.</span>
        </h2>
        <p className="lead">If you can type in it, you can talk to it. Put your cursor there and press the key.</p>
      </div>
      <div className="stage reveal flat" id="stage">
        <div className="stage-in" aria-hidden="true">
          <article className="sc is-on" data-w="dawn">
            <div className="win ui w-mail">
              <Bar title="Re: The twelfth" send />
              <div className="hw-row"><span>To</span>Maya</div>
              <div className="hw-row"><span>Subject</span>Re: The twelfth</div>
              <p className="hw-body">
                <Land>Hi Maya, the venue confirmed for the twelfth. They need final numbers by Monday, so could you check with the band and the caterer before the weekend?</Land>
              </p>
              <blockquote>Any word from the venue yet? People are starting to ask me about the date.</blockquote>
            </div>
          </article>

          <article className="sc" data-w="day">
            <div className="win ui w-chat">
              <aside>
                <b>Studio</b>
                <span># general</span>
                <span className="on"># releases</span>
                <span># design</span>
                <span># lunch</span>
              </aside>
              <div className="w-chat-m">
                <header className="bar bar-in"><b># releases</b></header>
                <div className="msg">
                  <i style={vars({ "--c": "#7aa7f0" })}>R</i>
                  <p><b>Ruva</b>Is it just me or did the release build go red?</p>
                </div>
                <div className="msg">
                  <i style={vars({ "--c": "#e8a26b" })}>T</i>
                  <p><b>Tino</b>Not just you. Anyone looking?</p>
                </div>
                <div className="hw-compose">
                  <p><Land>The build is green again. It was a stale cache on the runner. I’ve added a step that clears it, so it shouldn’t come back.</Land></p>
                  <em><Icon name="send" /></em>
                </div>
              </div>
            </div>
          </article>

          <article className="sc" data-w="night">
            <div className="win hw-dark w-term">
              <Bar title="agent · ~/code/jarvis" />
              <p className="hw-term">
                <small>Ready. What should we work on?</small>
                <span className="pr">›</span>{" "}
                <Land>
                  The settings page loses the shortcut when you switch windows. Find out why before you change anything, then write a test that fails for the same reason, and only fix it after that.
                </Land>
              </p>
            </div>
          </article>

          <article className="sc" data-w="mint">
            <div className="win ui w-notes">
              <aside>
                <b>Notes</b>
                <span className="on">Saturday<small>Call the plumber…</small></span>
                <span>Trip to Nyanga<small>Pack the big tent</small></span>
                <span>Book ideas<small>A lighthouse, but…</small></span>
              </aside>
              <div className="w-note">
                <h5>Saturday</h5>
                <p><Land>Call the plumber about the kitchen tap, book the car in for a service, buy stamps, and find out if Gogo needs a lift on Sunday.</Land></p>
              </div>
            </div>
          </article>

          <article className="sc" data-w="dusk">
            <div className="win w-doc">
              <Bar title="Chapter one" />
              <div className="page">
                <h5>The road out</h5>
                <p>We left before the sun did.</p>
                <p>
                  <Land>
                    The road out of town is quiet at that hour, and the only sound is the kettle rattling on the seat beside me. My mother packed it. She said you never know, and she was right about that.
                  </Land>
                </p>
              </div>
            </div>
          </article>

          <article className="sc" data-w="ember">
            <div className="win ui w-web">
              <Bar>
                <em><Icon name="lock" />ask.example</em>
              </Bar>
              <div className="ask">
                <h5>What do you want to know?</h5>
                <div className="hw-compose">
                  <p><Land>What’s the quietest week to visit Victoria Falls, and how early should I book a place within walking distance?</Land></p>
                  <em><Icon name="send" /></em>
                </div>
              </div>
            </div>
          </article>

          <article className="sc" data-w="blue">
            <div className="win w-rev ui">
              <Bar title="Load history from disk" />
              <pre>
                <span><u>41</u>{"  func load() -> [Entry] {"}</span>
                <span className="del"><u>42</u>{"-   try! decode(read(file))"}</span>
                <span className="add"><u>42</u>{"+   (try? decode(read(file))) ?? []"}</span>
                <span><u>43</u>{"  }"}</span>
              </pre>
              <div className="cmt">
                <p><Land>This reads really well. One thing: if the file is missing we return an empty list, and the caller can’t tell that apart from no history. Could we log it?</Land></p>
                <b>Comment</b>
              </div>
            </div>
          </article>

          <div className="fl fl-a" style={vars({ "--k": 16 })}>
            <small>You said</small>
            <p id="st-heard" />
          </div>
          <Pill id="st-pill" state="listen" />
        </div>
      </div>
      <div className="stage-foot">
        <div className="stage-name">
          <small id="st-no">1 of 7</small>
          <strong className="s" id="st-name">Mail</strong>
          <span id="st-tag">Replies that used to wait until tonight</span>
        </div>
        <div className="picks" id="picks" role="group" aria-label="Choose an app">
          {APPS.map((a, i) => (
            <button key={a.w} aria-label={a.name} aria-pressed={i === 0 ? "true" : "false"}>
              <i style={{ backgroundImage: `url(/assets/${a.w}-s.webp)` }} />
            </button>
          ))}
        </div>
      </div>
    </section>
  );
});
