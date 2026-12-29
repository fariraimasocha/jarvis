// Small pieces every section uses: icons, the pill, the key, window chrome.
import { memo, useEffect, useRef, type ReactNode } from "react";
import { makePill, type PillState } from "../lib/pill";

export const DMG = "/download/Jarvis.dmg";

export type IconName = "mark" | "down" | "gh" | "x" | "in" | "star" | "play" | "pause" | "check" | "arrow" | "search" | "lock" | "send";

export const Icon = ({ name, className }: { name: IconName; className?: string }) => (
  <svg className={className} aria-hidden="true">
    <use href={`#i-${name}`} />
  </svg>
);

/** Every icon on the page, drawn once and reused with <Icon>. */
export const Sprite = () => (
  <svg width="0" height="0" style={{ position: "absolute" }} aria-hidden="true">
    <symbol id="i-mark" viewBox="0 0 24 24">
      <g fill="currentColor">
        <rect x="1.2" y="9.6" width="2.2" height="4.8" rx="1.1" />
        <rect x="4.5" y="6.6" width="2.2" height="10.8" rx="1.1" />
        <rect x="7.8" y="3" width="2.2" height="18" rx="1.1" />
        <rect x="11.1" y="5.6" width="2.2" height="12.8" rx="1.1" />
        <rect x="14.4" y="7" width="2.2" height="10" rx="1.1" />
        <rect x="17.7" y="8.6" width="2.2" height="6.8" rx="1.1" />
        <rect x="21" y="10.4" width="2.2" height="3.2" rx="1.1" />
      </g>
    </symbol>
    <symbol id="i-down" viewBox="0 0 20 20">
      <path d="M10 3v9.5M5.8 8.8 10 13l4.2-4.2M4 16.5h12" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" />
    </symbol>
    <symbol id="i-gh" viewBox="0 0 16 16">
      <path fill="currentColor" d="M8 0C3.58 0 0 3.58 0 8c0 3.54 2.29 6.53 5.47 7.59.4.07.55-.17.55-.38 0-.19-.01-.82-.01-1.49-2.01.37-2.53-.49-2.69-.94-.09-.23-.48-.94-.82-1.13-.28-.15-.68-.52-.01-.53.63-.01 1.08.58 1.23.82.72 1.21 1.87.87 2.33.66.07-.52.28-.87.51-1.07-1.78-.2-3.64-.89-3.64-3.95 0-.87.31-1.59.82-2.15-.08-.2-.36-1.02.08-2.12 0 0 .67-.21 2.2.82a7.6 7.6 0 0 1 4 0c1.53-1.04 2.2-.82 2.2-.82.44 1.1.16 1.92.08 2.12.51.56.82 1.27.82 2.15 0 3.07-1.87 3.75-3.65 3.95.29.25.54.73.54 1.48 0 1.07-.01 1.93-.01 2.2 0 .21.15.46.55.38A8.01 8.01 0 0 0 16 8c0-4.42-3.58-8-8-8z" />
    </symbol>
    <symbol id="i-x" viewBox="0 0 24 24">
      <path fill="currentColor" d="M18.244 2.25h3.308l-7.227 8.26 8.502 11.24H16.17l-5.214-6.817L4.99 21.75H1.68l7.73-8.835L1.254 2.25H8.08l4.713 6.231zm-1.161 17.52h1.833L7.084 4.126H5.117z" />
    </symbol>
    <symbol id="i-in" viewBox="0 0 24 24">
      <path fill="currentColor" d="M20.447 20.452h-3.554v-5.569c0-1.328-.027-3.037-1.852-3.037-1.853 0-2.136 1.445-2.136 2.939v5.667H9.351V9h3.414v1.561h.046c.477-.9 1.637-1.85 3.37-1.85 3.601 0 4.267 2.37 4.267 5.455v6.286zM5.337 7.433a2.062 2.062 0 0 1-2.063-2.065 2.064 2.064 0 1 1 2.063 2.065zm1.782 13.019H3.555V9h3.564v11.452zM22.225 0H1.771C.792 0 0 .774 0 1.729v20.542C0 23.227.792 24 1.771 24h20.451C23.2 24 24 23.227 24 22.271V1.729C24 .774 23.2 0 22.222 0h.003z" />
    </symbol>
    <symbol id="i-star" viewBox="0 0 16 16">
      <path fill="currentColor" d="M8 .9 10.1 5.4l4.9.6-3.6 3.4.9 4.9L8 11.9l-4.3 2.4.9-4.9L1 6l4.9-.6z" />
    </symbol>
    <symbol id="i-play" viewBox="0 0 16 16">
      <path fill="currentColor" d="M4.5 2.6v10.8a.6.6 0 0 0 .92.5l8.3-5.4a.6.6 0 0 0 0-1L5.42 2.1a.6.6 0 0 0-.92.5z" />
    </symbol>
    <symbol id="i-pause" viewBox="0 0 16 16">
      <path fill="currentColor" d="M4 2.5h2.8v11H4zM9.2 2.5H12v11H9.2z" />
    </symbol>
    <symbol id="i-check" viewBox="0 0 16 16">
      <path d="m3 8.6 3.2 3.2L13 4.8" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" />
    </symbol>
    <symbol id="i-arrow" viewBox="0 0 16 16">
      <path d="M3 8h9.6M8.6 3.8 12.8 8l-4.2 4.2" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" />
    </symbol>
    <symbol id="i-search" viewBox="0 0 16 16">
      <path d="M7 12.2A5.2 5.2 0 1 0 7 1.8a5.2 5.2 0 0 0 0 10.4zM10.9 10.9l3.3 3.3" fill="none" stroke="currentColor" strokeWidth="1.7" strokeLinecap="round" />
    </symbol>
    <symbol id="i-lock" viewBox="0 0 16 16">
      <path fill="currentColor" d="M4.5 7V5a3.5 3.5 0 0 1 7 0v2h.3c.9 0 1.7.8 1.7 1.7v4.1c0 1-.8 1.7-1.7 1.7H4.2c-1 0-1.7-.8-1.7-1.7V8.7C2.5 7.8 3.3 7 4.2 7zm1.6 0h3.8V5a1.9 1.9 0 0 0-3.8 0z" />
    </symbol>
    <symbol id="i-send" viewBox="0 0 16 16">
      <path d="M8 13.2V3.2M3.6 7.4 8 3l4.4 4.4" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" />
    </symbol>
  </svg>
);

type PillProps = {
  id?: string;
  state?: PillState;
  /** Extra canvas pixels, for pills inside a scene that zooms. */
  crisp?: string;
  className?: string;
  time?: string;
  /** Only the waveform: no dot, no clock. */
  bare?: boolean;
  hidden?: boolean;
};

/** The Jarvis pill. Its waveform is drawn by lib/pill.ts; sections steer it with pillOf("#id"). */
export const Pill = memo(function Pill({ id, state = "idle", crisp, className, time = "0:00", bare, hidden }: PillProps) {
  const ref = useRef<HTMLDivElement>(null);
  useEffect(() => {
    const p = makePill(ref.current!);
    return () => p.destroy();
  }, []);
  return (
    <div ref={ref} id={id} className={className ? `pill ${className}` : "pill"} data-state={state} data-crisp={crisp} aria-hidden={hidden || undefined}>
      {!bare && <i className="pill-dot" />}
      <canvas className="pill-wave" />
      {!bare && <span className="pill-time">{time}</span>}
    </div>
  );
});

/** The two legends on the Option key. */
export const KeyFace = () => (
  <>
    <span className="key-top">⌥</span>
    <span className="key-word">option</span>
  </>
);

/** A window title bar with its three lights. */
export const Bar = ({ title, send, className, children }: { title?: string; send?: boolean; className?: string; children?: ReactNode }) => (
  <header className={className ? `bar ${className}` : "bar"}>
    <i />
    <i />
    <i />
    {title && <b>{title}</b>}
    {children}
    {send && <span className="bar-btn">Send</span>}
  </header>
);

export const Caret = () => <i className="caret" />;

/** Text that Jarvis pastes in: hidden until its scene gets the class `has`, then it lands with a highlight. */
export const Land = ({ children }: { children: ReactNode }) => (
  <>
    <span className="land">{children}</span>
    <Caret />
  </>
);

/** A tick and a line of text, for the short lists. */
export const Tick = ({ children }: { children: ReactNode }) => (
  <li>
    <Icon name="check" />
    {children}
  </li>
);
