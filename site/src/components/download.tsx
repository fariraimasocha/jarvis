// Every download link opens the same dialog: what to do next on a Mac, or "send yourself the link" anywhere else.
import { createContext, useCallback, useContext, useRef, useState, type MouseEvent, type ReactNode } from "react";
import { REPO } from "../lib/stars";
import { DMG, Icon } from "./ui";

const SITE = "https://jarvis.fariraimasocha.co.zw/";

export const copyText = async (text: string) => {
  try {
    await navigator.clipboard.writeText(text);
    return true;
  } catch {
    return false;
  }
};

const Ctx = createContext<(e: MouseEvent<HTMLAnchorElement>) => void>(() => {});

export function DownloadLink({ className, children }: { className?: string; children: ReactNode }) {
  const onClick = useContext(Ctx);
  return (
    <a className={className} href={DMG} download data-download onClick={onClick}>
      {children}
    </a>
  );
}

export function DownloadProvider({ children }: { children: ReactNode }) {
  const dlg = useRef<HTMLDialogElement>(null);
  const [phone, setPhone] = useState(false);
  const [share, setShare] = useState("Send me the link");

  const onDownload = useCallback((e: MouseEvent<HTMLAnchorElement>) => {
    const d = dlg.current;
    if (!d?.showModal) return;
    const isMac = /Mac/.test(navigator.platform || navigator.userAgent) && !navigator.maxTouchPoints;
    setPhone(!isMac);
    if (!isMac) e.preventDefault(); // the file is no use on a phone or a PC
    setTimeout(() => d.open || d.showModal(), isMac ? 250 : 0);
  }, []);

  const send = async () => {
    if (navigator.share) {
      try {
        await navigator.share({ title: "Jarvis for Mac", url: SITE });
      } catch {}
      return;
    }
    setShare((await copyText(SITE)) ? "Link copied" : "jarvis.fariraimasocha.co.zw");
  };

  return (
    <Ctx.Provider value={onDownload}>
      {children}
      <dialog className={phone ? "dlg phone" : "dlg"} id="dlg" ref={dlg} aria-labelledby={phone ? "dlg-p" : "dlg-t"} onClick={(e) => e.target === e.currentTarget && dlg.current?.close()}>
        <button className="dlg-x" aria-label="Close" data-close onClick={() => dlg.current?.close()}>
          <svg viewBox="0 0 16 16" aria-hidden="true">
            <path d="m4 4 8 8M12 4l-8 8" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" />
          </svg>
        </button>
        <div className="dlg-mac">
          <img src="/assets/icon.webp" alt="" width="56" height="56" />
          <h2 id="dlg-t">
            Jarvis is <span className="s">on its way.</span>
          </h2>
          <p className="dlg-sub">The download has started. Three things to do next:</p>
          <ol>
            <li>
              <b>Drag it to Applications</b>
              <span>Open Jarvis.dmg and drop the icon on the folder.</span>
            </li>
            <li>
              <b>Let your Mac open it</b>
              <span>macOS will warn you the first time. Click Done, then go to System Settings → Privacy &amp; Security and click Open Anyway.</span>
            </li>
            <li>
              <b>Allow the microphone and Accessibility</b>
              <span>Jarvis asks for both, then downloads its voice model once (about 575 MB).</span>
            </li>
          </ol>
          <div className="dlg-f">
            <a className="btn btn-dark" href={REPO} target="_blank" rel="noopener">
              <Icon name="star" />
              Star on GitHub
            </a>
            <a className="dlg-again" href={DMG} download>
              Download didn’t start?
            </a>
          </div>
        </div>
        <div className="dlg-phone">
          <img src="/assets/icon.webp" alt="" width="56" height="56" />
          <h2 id="dlg-p">
            Jarvis runs <span className="s">on a Mac.</span>
          </h2>
          <p className="dlg-sub">You need a Mac with an M1 chip or newer. Send yourself the link and open it there.</p>
          <div className="dlg-f">
            <button className="btn btn-dark" id="share" onClick={send}>
              {share}
            </button>
            <a className="dlg-again" href={DMG} download>
              Download it here anyway
            </a>
          </div>
        </div>
      </dialog>
    </Ctx.Provider>
  );
}
