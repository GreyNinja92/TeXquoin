import Link from "next/link";
import type { ReactNode } from "react";
import { Menu } from "@/components/Menu";
import shots from "@/lib/shots.json";
import { apps, github, pages, releases } from "@/lib/site";

type ShotName = keyof typeof shots;

/** An app's window, rounded exactly where its own corners are. */
export function Shot({ name, alt, sizes = "(max-width: 1200px) 100vw, 1200px", first = false }: { name: ShotName; alt: string; sizes?: string; first?: boolean }) {
  const { width, height, corner, version, preview } = shots[name];
  return (
    <span className="shot">
      <img src={`/images/${name}.webp?v=${version}`} srcSet={`/images/${name}-small.webp?v=${version} ${Math.round(width / 2)}w, /images/${name}.webp?v=${version} ${width}w`} sizes={sizes} width={width} height={height} alt={alt}
        style={{ borderRadius: `${corner}cqw`, backgroundImage: `url(${preview})` }} loading={first ? "eager" : "lazy"} fetchPriority={first ? "high" : undefined} decoding="async" />
    </span>
  );
}

/** A soft backdrop that a window sits on, or runs off the edge of. */
export function Stage({ view, children }: { view: "whole" | "left" | "right" | "panel" | "corner"; children: ReactNode }) {
  return <figure className={`stage ${view}`}>{children}</figure>;
}

export function JsonLd({ data }: { data: object }) {
  return <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(data).replace(/</g, "\\u003c") }} />;
}

export function Mark() {
  return (
    <svg viewBox="0 0 26 26" aria-hidden="true">
      <rect width="26" height="26" rx="6" fill="currentColor" />
      <path d="M6 8.2h9M10.5 8.2v9.6M14 12.6l6 7M20 12.6l-6 7" stroke="var(--bg)" strokeWidth="1.9" strokeLinecap="round" fill="none" />
    </svg>
  );
}

export function Header() {
  const links = (
    <>
      <Link href="/#apps">Apps</Link>
      <Link href="/#tex">TeX</Link>
      <Link href="/mactex-alternative/">MacTeX</Link>
      <Link href="/install-latex-on-mac/">Install guide</Link>
      <Link href="/faq/">FAQ</Link>
      <a href={github}>GitHub</a>
    </>
  );
  return (
    <header className="top">
      <div>
        <Link href="/" className="mark"><Mark />TeXquoin</Link>
        <nav className="wide" aria-label="Main">{links}</nav>
        <Menu>{links}</Menu>
        <a className="btn fill mini" href={releases}>Download</a>
      </div>
    </header>
  );
}

export function End() {
  return (
    <section className="end" id="download" aria-labelledby="download-title">
      <div>
        <div className="stack">
          <h2 id="download-title">Install LaTeX, then start writing.</h2>
          <p className="soft">Free and open source. Requires macOS 27 on a Mac with Apple silicon, and an internet connection for set-up.</p>
          <div className="actions"><a className="btn" href={releases}>Download from GitHub</a></div>
        </div>
        <ol>
          <li>Download TeXquoin and unzip it.</li>
          <li>Open it. It isn’t notarized by Apple, so macOS blocks it the first time: go to System Settings ▸ Privacy &amp; Security and click Open Anyway.</li>
          <li>Choose your apps and a size of TeX, and click Install.</li>
        </ol>
      </div>
    </section>
  );
}

export function Footer() {
  return (
    <footer className="foot">
      <div>
        <div className="stack" style={{ gap: 12 }}>
          <span className="mark"><Mark />TeXquoin</span>
          <p className="soft" style={{ maxWidth: "46ch" }}>An independent, open-source TeX distribution for macOS. Not affiliated with MacTeX, TeXstudio, Apple or the TeX Users Group.</p>
        </div>
        <div><b>TeXquoin</b><ul>{pages.map((p) => <li key={p.path}><Link href={p.path}>{p.label}</Link></li>)}<li><a href={releases}>Releases</a></li><li><a href={github}>Source code</a></li></ul></div>
        <div><b>Apps</b><ul>{apps.map((a) => <li key={a.id}><a href={a.repo}>{a.name}</a></li>)}<li><a href="https://tug.org/texlive/">TeX Live</a></li></ul></div>
      </div>
    </footer>
  );
}

export function Article({ title, lead, contents, children }: { title: string; lead: string; contents: [string, string][]; children: ReactNode }) {
  return (
    <main id="main" className="frame">
      <div className="title stack"><h1>{title}</h1><p className="lead">{lead}</p></div>
      <div className="article">
        <nav className="toc" aria-label="On this page">{contents.map(([id, label]) => <a key={id} href={`#${id}`}>{label}</a>)}</nav>
        <article className="prose">{children}</article>
      </div>
    </main>
  );
}
