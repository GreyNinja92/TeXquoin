"use client";
import { useRef, useState, type KeyboardEvent, type ReactNode } from "react";

/** One stage for several windows, with tabs to switch between them. */
export function Showcase({ views }: { views: { id: string; label: string; note: string; shot: ReactNode }[] }) {
  const [on, select] = useState(0);
  const [shown, show] = useState(0);
  const latest = useRef(0);
  const tabs = useRef<(HTMLButtonElement | null)[]>([]);
  const panels = useRef<(HTMLDivElement | null)[]>([]);
  // The window on show stays until the next one is ready to draw, so an empty frame never appears.
  const choose = async (i: number) => {
    select(i);
    latest.current = i;
    const picture = panels.current[i]?.querySelector("img");
    if (picture) {
      picture.loading = "eager";
      picture.decoding = "sync";
      await Promise.race([picture.decode().catch(() => {}), new Promise((done) => setTimeout(done, 4000))]);
    }
    if (latest.current === i) show(i);
  };
  const move = (e: KeyboardEvent) => {
    const step = { ArrowRight: 1, ArrowLeft: -1 }[e.key];
    if (!step) return;
    e.preventDefault();
    const next = (on + step + views.length) % views.length;
    choose(next);
    tabs.current[next]?.focus();
  };
  return (
    <div className="showcase">
      <div className="stage">
        <div className="tabs" role="tablist" aria-label="The three apps" onKeyDown={move}>
          {views.map((v, i) => (
            <button key={v.id} ref={(b) => { tabs.current[i] = b; }} role="tab" id={`tab-${v.id}`} aria-controls={`view-${v.id}`} aria-selected={i === on} tabIndex={i === on ? 0 : -1} title={v.note} onClick={() => choose(i)}>{v.label}</button>
          ))}
        </div>
        <div className="views">
          {views.map((v, i) => <div key={v.id} ref={(d) => { panels.current[i] = d; }} role="tabpanel" id={`view-${v.id}`} aria-labelledby={`tab-${v.id}`} className={`${v.id}${i === shown ? " on" : ""}`}>{v.shot}</div>)}
        </div>
      </div>
    </div>
  );
}
