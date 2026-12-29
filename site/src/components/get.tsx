import { memo, useEffect, useRef, useState } from "react";
import { REPO, formatStars, useStars } from "../lib/stars";
import { DownloadLink, copyText } from "./download";
import { Icon, Tick } from "./ui";

const CLONE = "git clone https://github.com/fariraimasocha/jarvis.git && cd jarvis && make install";

/** The star count in big type. It says "GitHub" until the number is known. */
function StarBig() {
  const stars = useStars();
  return <span data-stars-big>{stars === null ? "GitHub" : formatStars(stars)}</span>;
}

function CopyButton() {
  const [label, setLabel] = useState("Copy the commands");
  const timer = useRef(0);
  useEffect(() => () => clearTimeout(timer.current), []);
  const copy = async () => {
    setLabel((await copyText(CLONE)) ? "Copied" : "Copy didn’t work");
    clearTimeout(timer.current);
    timer.current = window.setTimeout(() => setLabel("Copy the commands"), 2200);
  };
  return (
    <button className="btn btn-line" id="copy-cmd" data-copy={CLONE} onClick={copy}>
      <span aria-live="polite">{label}</span>
    </button>
  );
}

/** Three ways to get Jarvis. All of them are free. */
export const Get = memo(function Get() {
  return (
    <section className="sec" id="get">
      <div className="head reveal">
        <h2 className="h2">
          Free. <span className="s">All of it.</span>
        </h2>
        <p className="lead">No trial and no paid version. Jarvis is open source under the MIT license.</p>
      </div>
      <div className="plans stagger">
        <article className="plan">
          <h3>Give it a star</h3>
          <p className="amt">
            <Icon name="star" />
            <StarBig />
          </p>
          <p>A star costs nothing and helps other people find Jarvis.</p>
          <ul>
            <Tick>Follow new releases</Tick>
            <Tick>Report a bug</Tick>
            <Tick>Suggest an idea</Tick>
          </ul>
          <a className="btn btn-line" href={REPO} target="_blank" rel="noopener">
            <Icon name="gh" />
            Star on GitHub
          </a>
        </article>
        <article className="plan plan-f">
          <h3>Download the app</h3>
          <p className="amt">$0</p>
          <p>A ready-made app. Drag it to Applications and start talking.</p>
          <ul>
            <Tick>Everything on this page</Tick>
            <Tick>macOS 14.2 or later</Tick>
            <Tick>M1 chip or newer</Tick>
          </ul>
          <DownloadLink className="btn btn-light">
            <Icon name="down" />
            Download for Mac
          </DownloadLink>
        </article>
        <article className="plan">
          <h3>Build it yourself</h3>
          <p className="amt amt-c">
            <code>make install</code>
          </p>
          <p>It’s a small Swift package. Clone it, read it, change it.</p>
          <ul>
            <Tick>Swift 6 and whisper.cpp</Tick>
            <Tick>No Xcode project needed</Tick>
            <Tick>Pull requests welcome</Tick>
          </ul>
          <CopyButton />
        </article>
      </div>
    </section>
  );
});

/** Open the question with this id. Links that point at a question call it. */
export const openQ = (id: string) => {
  const d = document.getElementById(id);
  if (d instanceof HTMLDetailsElement) d.open = true;
};

export const Faq = memo(function Faq() {
  return (
    <section className="sec" id="faq">
      <div className="head reveal">
        <h2 className="h2">
          Good <span className="s">questions.</span>
        </h2>
      </div>
      <div className="faq reveal">
        <details id="first-open">
          <summary>My Mac says it can’t check Jarvis. What do I do?</summary>
          <div>
            <p>That’s expected the first time. Jarvis is a free project and isn’t notarized by Apple yet, so macOS asks you to confirm that you want it.</p>
            <ol>
              <li>Open Jarvis, then click <b>Done</b> on the warning.</li>
              <li>Go to <b>System Settings → Privacy &amp; Security</b> and scroll down.</li>
              <li>Click <b>Open Anyway</b> next to Jarvis and confirm.</li>
            </ol>
            <p>
              You only do this once for each version. If you’d rather not, you can{" "}
              <a href={`${REPO}#build-from-source`} target="_blank" rel="noopener">build it from the source code</a>.
            </p>
          </div>
        </details>
        <details>
          <summary>Which Macs does it run on?</summary>
          <div>
            <p>Any Mac with Apple silicon (M1 or newer) on macOS 14.2 or later. Intel Macs aren’t supported. You’ll need about 600 MB of space for the voice model.</p>
          </div>
        </details>
        <details>
          <summary>Does it really work offline?</summary>
          <div>
            <p>Yes. The first time you open Jarvis it downloads the voice model, about 575 MB. After that it needs no connection at all. Turn your Wi-Fi off and try it.</p>
          </div>
        </details>
        <details>
          <summary>Which languages does it understand?</summary>
          <div>
            <p>English only for now.</p>
          </div>
        </details>
        <details>
          <summary>Why does it need Accessibility permission?</summary>
          <div>
            <p>For two things: noticing when you press the shortcut key in any app, and pasting the text at your cursor. macOS puts both behind that one permission. It also asks for the microphone, so it can hear you.</p>
          </div>
        </details>
        <details>
          <summary>Do the words appear while I’m talking?</summary>
          <div>
            <p>No. They arrive together, a moment after you stop. Jarvis listens to the whole thing first, which helps it get punctuation and tricky words right.</p>
          </div>
        </details>
        <details>
          <summary>Where are my recordings kept?</summary>
          <div>
            <p>
              In a folder on your Mac: <code>~/Library/Application Support/Jarvis</code>. You can delete one from History, or all of them in Settings under Storage.
            </p>
          </div>
        </details>
        <details>
          <summary>Is it really free?</summary>
          <div>
            <p>Yes. There’s no paid version. The code is on GitHub under the MIT license, so you can use it, change it and share it.</p>
          </div>
        </details>
      </div>
    </section>
  );
});
