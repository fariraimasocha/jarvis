import { memo, useEffect } from "react";
import { mmss, q, reduce, vars, watch } from "../lib/motion";
import { Caret, KeyFace, Pill } from "./ui";

const pic = (name: string) => vars({ "--pic": `url(/assets/${name}-s.webp)` });

/** Close-ups of the small things, then the numbers and the details. */
export const Craft = memo(function Craft() {
  // The clock tile counts up once a second while it is on screen.
  useEffect(() => {
    if (reduce()) return;
    const c = q("#mt-clock"), vis = watch(c);
    let n = 7;
    const id = setInterval(() => {
      if (!vis.on || document.hidden) return;
      n = n >= 59 ? 1 : n + 1;
      c.textContent = mmss(n);
    }, 1000);
    return () => { clearInterval(id); vis.stop(); };
  }, []);

  return (
    <section className="sec" id="craft">
      <div className="head reveal">
        <h2 className="h2">
          Small app, <span className="s">sweated details.</span>
        </h2>
        <p className="lead">It’s on screen for a few seconds at a time. Those seconds should feel good.</p>
      </div>
      <div className="macro wrap stagger" aria-hidden="true">
        <figure className="mt mt-wave">
          <Pill id="mt-wave" className="pill-bare" state="listen" bare />
          <figcaption>It moves with your voice</figcaption>
        </figure>
        <figure className="mt mt-ring" style={pic("blue")}>
          <i className="ring" />
          <figcaption>A moment to think</figcaption>
        </figure>
        <figure className="mt mt-key" style={pic("dawn")}>
          <div className="key key-l"><KeyFace /></div>
          <figcaption>One key to learn</figcaption>
        </figure>
        <figure className="mt mt-dot">
          <i />
          <figcaption>You always know it’s on</figcaption>
        </figure>
        <figure className="mt mt-clock">
          <b id="mt-clock">0:07</b>
          <figcaption>Take your time</figcaption>
        </figure>
        <figure className="mt mt-caret" style={pic("ember")}>
          <b>Right here<Caret /></b>
          <figcaption>Exactly where you were</figcaption>
        </figure>
      </div>
      <div className="nums wrap stagger">
        <div><b>0</b><span>accounts to make</span></div>
        <div><b>0</b><span>servers involved</span></div>
        <div><b>1</b><span>key to remember</span></div>
        <div><b data-count="575">575</b><span>MB, downloaded once</span></div>
      </div>
      <div className="bits wrap stagger">
        <div>
          <kbd>esc</kbd>
          <b>Changed your mind?</b>
          <p>Press Escape and the recording is gone. Nothing gets pasted.</p>
        </div>
        <div>
          <kbd>⌘ V</kbd>
          <b>Your clipboard survives</b>
          <p>Whatever you had copied is still there after Jarvis pastes.</p>
        </div>
        <div>
          <kbd>“ ”</kbd>
          <b>Spaces in the right place</b>
          <p>Carry on mid-sentence and Jarvis adds the space when it’s needed.</p>
        </div>
        <div>
          <kbd>♪</kbd>
          <b>Soft start and stop sounds</b>
          <p>So you know it heard you without looking. Turn them off if you like.</p>
        </div>
      </div>
    </section>
  );
});
