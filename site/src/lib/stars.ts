// The GitHub star count. One request for the whole page, remembered for fifteen minutes.
import { useEffect, useSyncExternalStore } from "react";

export const REPO = "https://github.com/fariraimasocha/jarvis";
const KEY = "jarvis-stars";

let count: number | null = null;
let started = false;
const subs = new Set<() => void>();
const publish = (n: number) => { count = n; subs.forEach((f) => f()); };

function start() {
  if (started) return;
  started = true;
  let old: { n: number; t: number } | null = null;
  try { old = JSON.parse(localStorage.getItem(KEY) || "null"); } catch {}
  if (old && Number.isFinite(old.n)) {
    publish(old.n);
    if (Date.now() - old.t < 15 * 60e3) return;
  }
  fetch("https://api.github.com/repos/fariraimasocha/jarvis", { headers: { Accept: "application/vnd.github+json" } })
    .then((r) => (r.ok ? r.json() : Promise.reject(r.status)))
    .then((d: { stargazers_count?: number }) => {
      const n = d.stargazers_count;
      if (typeof n !== "number" || !Number.isFinite(n)) return;
      publish(n);
      try { localStorage.setItem(KEY, JSON.stringify({ n, t: Date.now() })); } catch {}
    })
    .catch(() => {}); // Rate limited or offline: the button still says Star and still works.
}

const subscribe = (f: () => void) => { subs.add(f); return () => { subs.delete(f); }; };

/** The number of stars, or null until it is known. */
export function useStars() {
  useEffect(start, []);
  return useSyncExternalStore(subscribe, () => count, () => null);
}

export const formatStars = (n: number) => (n < 1000 ? String(n) : `${(n / 1000).toFixed(n < 10000 ? 1 : 0).replace(/\.0$/, "")}k`);
