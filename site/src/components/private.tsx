import { memo, useEffect } from "react";
import { q, reduce, script, watch } from "../lib/motion";
import { pillOf } from "../lib/pill";
import { REPO } from "../lib/stars";
import { Caret, Icon, Pill } from "./ui";

const ONLINE = ["Add oat milk to the shopping list.", "Remind me to call the bank before noon."];
const OFFLINE = ["The Wi-Fi is off.", "Jarvis is still listening, and still typing.", "It never needed the internet for this."];

/** Privacy: a Wi-Fi switch that changes nothing about the dictation. */
export const Private = memo(function Private() {
  useEffect(() => {
    const box = q("#wifi"), sw = q<HTMLButtonElement>("#wifi-sw"), out = q("#wifi-say"), label = q("#wifi-t"), hint = q("#wifi-hint");
    const P = pillOf("#wifi-pill"), vis = watch(box);
    const s = script(() => vis.on, async (wait, list: string[]) => {
      out.textContent = "";
      if (reduce()) { out.textContent = list.join(" "); P.set("listen"); return; }
      for (const line of list) {
        P.set("listen"); await wait(1900); P.set("busy"); await wait(850);
        P.set("listen");
        const e = document.createElement("span");
        e.className = "new";
        e.textContent = (out.childNodes.length ? " " : "") + line;
        out.append(e);
        await wait(500);
      }
      await wait(3200);
      s.run(list);
    });
    const flip = () => {
      const on = box.dataset.on === "0";
      box.dataset.on = on ? "1" : "0";
      sw.setAttribute("aria-checked", String(on));
      label.textContent = on ? "On" : "Off";
      hint.textContent = on ? "Back online. Jarvis didn’t notice." : "See? Nothing changed.";
      s.run(on ? ONLINE : OFFLINE);
    };
    sw.addEventListener("click", flip);
    s.run(box.dataset.on === "0" ? OFFLINE : ONLINE);
    return () => { sw.removeEventListener("click", flip); s.stop(); vis.stop(); };
  }, []);

  return (
    <section className="sec" id="private">
      <div className="priv wrap reveal flat" id="priv">
        <div className="priv-c">
          <h2 className="h2">
            <span className="nb">Turn the Wi-Fi off.</span> <span className="s">Keep talking.</span>
          </h2>
          <p>The voice model lives on your Mac and runs on its own chip. There’s no server on the other end, so your voice has nowhere else to go.</p>
          <ul>
            <li><Icon name="check" /><span><b>No account.</b> Open it and start.</span></li>
            <li><Icon name="check" /><span><b>No analytics.</b> It doesn’t report back.</span></li>
            <li><Icon name="check" /><span><b>Your history is a folder.</b> Delete it any time.</span></li>
            <li>
              <Icon name="check" />
              <span>
                <b>Open code.</b>{" "}
                <a href={REPO} target="_blank" rel="noopener">Read every line.</a>
              </span>
            </li>
          </ul>
        </div>
        <div className="wifi" id="wifi" data-on="1">
          <div className="wifi-card">
            <button className="wifi-row" role="switch" aria-checked="true" id="wifi-sw">
              <svg viewBox="0 0 24 24" className="wifi-i" aria-hidden="true">
                <path className="a" d="M12 19.2 14.6 16a3.8 3.8 0 0 0-5.2 0z" fill="currentColor" />
                <path className="b" d="M6.9 13a7.4 7.4 0 0 1 10.2 0" />
                <path className="c" d="M3.8 9.4a12 12 0 0 1 16.4 0" />
                <path className="x" d="M4 4l16 16" />
              </svg>
              <span>
                <b>Wi-Fi</b>
                <small id="wifi-t">On</small>
              </span>
              <i className="sw" />
            </button>
            <p className="wifi-say">
              <span id="wifi-say" />
              <Caret />
            </p>
            <Pill id="wifi-pill" state="listen" />
          </div>
          <p className="wifi-hint" id="wifi-hint">Go on, flip the switch.</p>
        </div>
      </div>
    </section>
  );
});
