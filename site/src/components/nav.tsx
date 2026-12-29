import { memo, useEffect, useRef, useState } from "react";
import { REPO, formatStars, useStars } from "../lib/stars";
import { DownloadLink } from "./download";
import { Icon } from "./ui";

export const Nav = memo(function Nav() {
  const [open, setOpen] = useState(false);
  const burger = useRef<HTMLButtonElement>(null);
  const stars = useStars();

  // While the phone menu is open, a tap outside or Escape closes it.
  useEffect(() => {
    if (!open) return;
    const ac = new AbortController();
    document.addEventListener("pointerdown", (e) => { if (!(e.target as Element).closest("#nav")) setOpen(false); }, { signal: ac.signal });
    addEventListener("keydown", (e) => { if (e.key === "Escape") { setOpen(false); burger.current?.focus(); } }, { signal: ac.signal });
    return () => ac.abort();
  }, [open]);

  return (
    <header className="nav" id="nav">
      <a className="brand" href="#top" aria-label="Jarvis, back to top">
        <Icon name="mark" />
        <b>Jarvis</b>
      </a>
      <nav className={open ? "links open" : "links"} id="menu" aria-label="Main" onClick={(e) => { if ((e.target as Element).closest("a")) setOpen(false); }}>
        <a href="#anywhere">Any app</a>
        <a href="#speed">Speed</a>
        <a href="#how">How it works</a>
        <a href="#private">Privacy</a>
        <a href="#faq">FAQ</a>
        <DownloadLink className="menu-dl">Download for Mac</DownloadLink>
      </nav>
      <div className="nav-end">
        <DownloadLink className="btn btn-dark btn-s nav-dl">
          <Icon name="down" />
          Download
        </DownloadLink>
        <a
          className="btn btn-line btn-s star"
          href={REPO}
          target="_blank"
          rel="noopener"
          aria-label={stars === null ? "Star Jarvis on GitHub" : `Star Jarvis on GitHub. ${stars} ${stars === 1 ? "star" : "stars"} so far`}
        >
          <Icon name="gh" />
          <span className="star-word">Star</span>
          <i className="star-sep" />
          <Icon name="star" className="star-ico" />
          <span className="star-n" data-stars hidden={stars === null}>
            {stars === null ? "" : formatStars(stars)}
          </span>
        </a>
        <button className="burger" id="burger" ref={burger} aria-label="Menu" aria-expanded={open} aria-controls="menu" onClick={() => setOpen((o) => !o)}>
          <i />
          <i />
        </button>
      </div>
    </header>
  );
});
