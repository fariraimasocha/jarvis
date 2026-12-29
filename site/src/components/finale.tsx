import { memo } from "react";
import { REPO } from "../lib/stars";
import { DownloadLink } from "./download";
import { openQ } from "./get";
import { Icon, Pill, type IconName } from "./ui";

export const Finale = memo(function Finale() {
  return (
    <section className="fin" id="fin">
      <div className="fin-l" aria-hidden="true">
        <i />
        <i />
        <i />
      </div>
      <div className="fin-f" aria-hidden="true">
        <div className="ff ff-1" data-drift="1.2"><small>To Priya</small>Thursday at ten works for me.</div>
        <div className="ff ff-2" data-drift="-.8"><small>Prompt</small>Read the failing test first.</div>
        <div className="ff ff-3" data-drift="1.6"><small>Notes</small>Move the lemon tree.</div>
        <div className="ff ff-4" data-drift="-1.3"><small>Tendai</small>Ten minutes late. Order me a coffee?</div>
      </div>
      <div className="fin-c">
        <img className="reveal" src="/assets/icon.webp" alt="" width="72" height="72" loading="lazy" />
        <h2 className="fin-t reveal">
          Just <span className="s">say it.</span>
        </h2>
        <p className="reveal">Free for Mac. Ready when you are.</p>
        <div className="cta reveal">
          <DownloadLink className="btn btn-light">
            <Icon name="down" />
            Download for Mac
          </DownloadLink>
          <a className="btn btn-glass" href={REPO} target="_blank" rel="noopener">
            <Icon name="star" />
            Star on GitHub
          </a>
        </div>
      </div>
      <Pill id="fin-pill" state="listen" hidden />
    </section>
  );
});

/** Where to find the author, the same links as on fariraimasocha.co.zw. */
const SOCIAL: { name: string; icon: IconName; href: string }[] = [
  { name: "GitHub", icon: "gh", href: "https://github.com/fariraimasocha" },
  { name: "X", icon: "x", href: "https://x.com/fariraimasocha" },
  { name: "LinkedIn", icon: "in", href: "https://www.linkedin.com/in/fariraimasocha" },
];

export const Footer = memo(function Footer() {
  return (
    <footer className="foot">
      <div className="foot-in">
        <div className="foot-b">
          <Icon name="mark" />
          <p className="s">Talk instead of typing.</p>
        </div>
        <nav aria-label="Jarvis">
          <b>Jarvis</b>
          <a href="#anywhere">Any app</a>
          <a href="#speed">Speed</a>
          <a href="#how">How it works</a>
          <a href="#private">Privacy</a>
        </nav>
        <nav aria-label="Get it">
          <b>Get it</b>
          <DownloadLink>Download</DownloadLink>
          <a href="#first-open" data-open="first-open" onClick={() => openQ("first-open")}>First time opening</a>
          <a href="#faq">FAQ</a>
        </nav>
        <nav aria-label="Open source">
          <b>Open source</b>
          <a href={REPO} target="_blank" rel="noopener">GitHub</a>
          <a href={`${REPO}/issues`} target="_blank" rel="noopener">Report a bug</a>
          <a href={`${REPO}/blob/main/LICENSE`} target="_blank" rel="noopener">MIT license</a>
        </nav>
        <nav aria-label="Made with">
          <b>Made with</b>
          <a href="https://github.com/ggml-org/whisper.cpp" target="_blank" rel="noopener">whisper.cpp</a>
          <a href="https://github.com/snakers4/silero-vad" target="_blank" rel="noopener">Silero VAD</a>
          <a href="https://fonts.google.com/specimen/Onest" target="_blank" rel="noopener">Onest</a>
          <a href="https://github.com/productiontype/Newsreader" target="_blank" rel="noopener">Newsreader</a>
        </nav>
      </div>
      <div className="foot-l">
        <div className="foot-by">
          <span>
            Made by <a href="https://fariraimasocha.co.zw" target="_blank" rel="noopener">Farirai Masocha</a>
          </span>
          <div className="soc">
            {SOCIAL.map((s) => (
              <a key={s.icon} href={s.href} target="_blank" rel="noopener me" aria-label={`Farirai on ${s.name}`} title={s.name}>
                <Icon name={s.icon} />
              </a>
            ))}
          </div>
        </div>
        <a href="#top">Back to top</a>
      </div>
    </footer>
  );
});
