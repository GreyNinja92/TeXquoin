"use client";
import { useRef, type ReactNode } from "react";

/** The links on a small screen. Closes when one is chosen, or with Escape. */
export function Menu({ children }: { children: ReactNode }) {
  const details = useRef<HTMLDetailsElement>(null);
  const close = () => details.current?.removeAttribute("open");
  return (
    <details className="menu" ref={details} onKeyDown={(e) => e.key === "Escape" && close()}>
      <summary>Menu</summary>
      <nav aria-label="Menu" onClick={close}>{children}</nav>
    </details>
  );
}
