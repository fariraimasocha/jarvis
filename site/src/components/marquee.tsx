import { Fragment, memo, useEffect, type ReactNode } from "react";
import { q, watch } from "../lib/motion";
import { Icon, KeyFace } from "./ui";

// One maker per kind of tile.
const T = {
  pill: (s: string, wave: number) => <div className="t t-pill"><i /><i className="sw" data-wv={wave} />{s}</div>,
  out: (s: string) => <div className="t t-out">{s}</div>,
  inn: (s: string) => <div className="t t-in">{s}</div>,
  mail: (a: string, b: string) => <div className="t t-mail"><div><b>{a}</b><span>{b}</span></div></div>,
  term: (s: string) => <div className="t t-term"><em>›</em><span>{s}</span></div>,
  note: (s: string) => <div className="t t-note">{s}</div>,
  search: (s: string) => <div className="t t-search"><Icon name="search" />{s}</div>,
  key: () => <div className="t t-key"><div className="key"><KeyFace /></div></div>,
  commit: (a: string, s: string) => <div className="t t-commit"><em>{a}</em>{s}</div>,
  list: (a: string, b: string) => <div className="t t-list"><i /><div><b>{a}</b><span>{b}</span></div></div>,
  wpm: (n: string) => <div className="t t-wpm"><b>{n}</b><span>words<br />a minute</span></div>,
};

const ROWS: ReactNode[][] = [
  [
    T.pill("0:14", 0),
    T.out("Can you bring the big umbrella? It’s coming down sideways here."),
    T.mail("Re: Tuesday’s numbers", "They look right to me. The dip in week three was the public holiday, not the change we made."),
    T.key(),
    T.term("Write the migration, but don’t run it. I want to read it first."),
    T.note("the shop on Fife Avenue has the good bread"),
    T.search("how long to boil an egg at altitude"),
    T.wpm("142"),
    T.inn("Happy birthday! Cake at four, don’t eat lunch."),
  ],
  [
    T.commit("fix", "keep the cursor where it was after a paste"),
    T.inn("I’m outside. Take your time, I’ve got a podcast."),
    T.pill("0:42", 3),
    T.list("Call the school about Thursday", "Tomorrow, 08:30"),
    T.mail("Thank you", "I meant to write sooner. The jam didn’t last the weekend, and neither did the biscuits."),
    T.pill("1:08", 6),
    T.term("Why is this test only slow on Mondays? Look at the seed data."),
    T.out("Yes to Saturday. I’ll bring the charcoal and the bad jokes."),
    T.search("bus from Harare to Mutare, Friday morning"),
  ],
  [
    T.note("name idea: Lantern. check nobody has it"),
    T.pill("0:09", 2),
    T.term("Rename it everywhere, including the docs and the error messages."),
    T.mail("Feedback on your draft", "The second half is the best thing you’ve written. I’d cut the first page and start with the dog."),
    T.out("Landed! Bags are slow. See you in twenty."),
    T.list("Water the tomatoes", "Every evening until it rains"),
    T.key(),
    T.commit("docs", "explain how to change the shortcut"),
    T.inn("Which one’s the good plumber?"),
    T.pill("0:27", 7),
  ],
];

export const Marquee = memo(function Marquee() {
  // The rows only move while they are on screen.
  useEffect(() => {
    const box = q("#mq"), w = watch(box, "100px");
    w.cb = (on) => box.classList.toggle("off", !on);
    return () => w.stop();
  }, []);

  return (
    <section className="mq-sec" aria-label="Things people say out loud instead of typing">
      <div className="mq reveal flat" id="mq">
        <p className="mq-note">
          Everything here was <span className="s">said</span>, not typed.
        </p>
        <div className="mq-rows" aria-hidden="true">
          {ROWS.map((row, r) => (
            <div className="mq-row" key={r}>
              {/* Each row is written twice so the loop has no seam. */}
              {[0, 1].map((half) => row.map((tile, i) => <Fragment key={`${half}-${i}`}>{tile}</Fragment>))}
            </div>
          ))}
        </div>
      </div>
    </section>
  );
});
