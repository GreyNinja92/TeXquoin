import Link from "next/link";
import { Picker } from "@/components/Picker";
import { JsonLd, Shot, Stage } from "@/components/parts";
import { Showcase } from "@/components/Showcase";
import { faq } from "@/lib/faq";
import { apps, github, pageMetadata, releases, siteURL, version } from "@/lib/site";

const description = "Install LaTeX on your Mac in one go. TeXsuite is a free TeX distribution for macOS: TeX Live, a LaTeX editor, a BibTeX reference manager and an equation editor.";
export const metadata = pageMetadata("/", "TeXsuite: LaTeX for Mac, with TeX Live and three native apps", description);

const data = [
  { "@context": "https://schema.org", "@type": "WebSite", name: "TeXsuite", url: `${siteURL}/`, description, inLanguage: "en" },
  {
    "@context": "https://schema.org", "@type": "SoftwareApplication", name: "TeXsuite", description, url: `${siteURL}/`, softwareVersion: version,
    applicationCategory: "UtilitiesApplication", operatingSystem: "macOS 27 or later, Apple silicon", downloadUrl: releases, sameAs: github,
    license: "https://opensource.org/license/bsd-3-clause", image: `${siteURL}/images/share.png`, screenshot: `${siteURL}/images/setup.webp`,
    offers: { "@type": "Offer", price: "0", priceCurrency: "USD" },
  },
];

const reasons = [
  ["Current from the first day", "TeX Live is downloaded during set-up from a fast CTAN mirror, so you start with today’s packages."],
  ["Beside MacTeX", "Another TeX stays installed, and stays the default until the new one is complete. Remove TeXsuite’s TeX and it takes over again."],
  ["Checked before it’s installed", "The installer and the package list must carry TeX Live’s signature, and every package must match its checksum."],
  ["Works with other editors", "TeX is linked at /Library/TeX/texbin, the place MacTeX uses, so other Mac TeX apps and Terminal can find it."],
  ["Your languages", "Small and Everyday add hyphenation and fonts for the languages in your Mac’s settings."],
  ["Packages without sudo", "The TeX folder belongs to you. Add a package with tlmgr install, or update them all from TeXsuite."],
];

const common = ["What is TeXsuite?", "Can I keep MacTeX?", "Which Macs does it run on?", "Why does macOS block TeXsuite the first time?", "How do I remove it?"];
const questions = faq.flatMap((g) => g.items).filter((i) => common.includes(i.q));

export default function Home() {
  return (
    <main id="main">
      {data.map((d) => <JsonLd key={d["@type"]} data={d} />)}
      <div className="frame">
        <section className="hero">
          <div className="stack">
            <h1>LaTeX for the Mac, set up in one go</h1>
            <p className="lead">TeXsuite installs TeX Live and three native apps: an editor, a reference manager and an equation editor. Choose what you want and click Install.</p>
            <div className="actions"><a className="btn fill" href={releases}>Download TeXsuite</a><Link className="btn" href="/mactex-alternative/">Compare with MacTeX</Link></div>
            <p className="soft small">Version {version}, an early release. Free and open source, for macOS 27 on Apple silicon.</p>
          </div>
          <Showcase views={[
            { id: "texfolio", label: "TeXfolio", note: "Write LaTeX and see it typeset", shot: <Shot first name="texfolio" sizes="(max-width: 1200px) 92vw, 1000px" alt="TeXfolio, the LaTeX editor, with source on the left and the typeset PDF on the right" /> },
            { id: "bibstudio", label: "BibStudio", note: "Keep your references in order", shot: <Shot name="bibstudio" sizes="(max-width: 1200px) 92vw, 1000px" alt="BibStudio, the reference manager, showing a library of papers and the fields of the selected one" /> },
            { id: "texset", label: "TeXset", note: "Typeset one equation for any app", shot: <Shot name="texset" sizes="(max-width: 1200px) 70vw, 760px" alt="TeXset, the equation editor, with a typeset equation, its source and a history of earlier ones" /> },
          ]} />
        </section>

        <section id="apps" aria-label="The three apps">
          <div className="cells">
            {apps.map((a) => (
              <div key={a.id}>
                <img className="icon" src={`/images/icon-${a.id}.webp`} width={56} height={56} alt="" />
                <h2 style={{ fontSize: 24, letterSpacing: "-0.03em" }}><a href={`#${a.id}`} style={{ textDecoration: "none" }}>{a.name}</a></h2>
                <p>{a.role}. {a.summary}. A modern successor to {a.replaces}.</p>
              </div>
            ))}
          </div>
        </section>

        <section className="band app" id="texfolio">
          <header>
            <h2>Write in a LaTeX editor made for macOS 27</h2>
            <p className="lead">TeXfolio puts source beside PDF in one window. The controls float over your work, and a minimap shows your sections and any problems.</p>
          </header>
          <Stage view="left"><Shot name="texfolio" sizes="(max-width: 860px) 170vw, 1560px" alt="A LaTeX article open in TeXfolio, with coloured source and a floating minimap that names each section" /></Stage>
          <div className="points">
            <div><h3>Suggestions as you type</h3><p>Commands, environments, labels, file names, and citation keys from any .bib file beside your document.</p></div>
            <div><h3>Errors where they happen</h3><p>Unmatched brackets, missing labels and TeX errors are written beside the line that caused them.</p></div>
            <div><h3>Every engine you use</h3><p>pdfLaTeX, XeLaTeX, LuaLaTeX and latexmk, with BibTeX or Biber, or your own scripts.</p></div>
          </div>
        </section>

        <section className="pair">
          <div className="stack">
            <h2>Ask Claude about your document</h2>
            <p className="lead">Claude can read your outline, edit the source and typeset it from inside TeXfolio. Every edit goes into the document’s undo history.</p>
            <p className="soft">It’s optional, and needs Claude Code signed in on your Mac or your own API key. Nothing is sent until you ask.</p>
          </div>
          <Stage view="corner"><Shot name="claude" sizes="(max-width: 860px) 210vw, 1300px" alt="The Claude panel in TeXfolio after adding an equation to the Proof section and typesetting the document" /></Stage>
        </section>

        <section className="band app" id="bibstudio">
          <header>
            <h2>Manage BibTeX references in the file itself</h2>
            <p className="lead">BibStudio edits your .bib file directly, with no separate database. Publications you don’t touch are saved back byte for byte.</p>
          </header>
          <Stage view="right"><Shot name="bibstudio" sizes="(max-width: 860px) 170vw, 1560px" alt="A BibTeX library in BibStudio, with the list of papers and the fields of the selected one" /></Stage>
          <div className="points">
            <div><h3>Add a paper quickly</h3><p>Paste a DOI, an arXiv id or BibTeX, or drop in a PDF and BibStudio looks up the DOI inside it.</p></div>
            <div><h3>Cite from anywhere</h3><p>Drag a paper into your editor as \cite, or select part of a title in any app and press ⇧⌘J.</p></div>
            <div><h3>Switch from BibDesk freely</h3><p>It reads and writes BibDesk’s linked files, groups and smart groups, so both apps can open the library.</p></div>
          </div>
        </section>

        <section className="pair" id="texset">
          <Stage view="panel"><Shot name="texset" sizes="(max-width: 860px) 100vw, 700px" alt="TeXset with the Euler product typeset above its LaTeX source, and earlier equations in the sidebar" /></Stage>
          <div className="stack">
            <h2>Put a LaTeX equation in any app</h2>
            <p className="lead">Type it in TeXset, watch it typeset, and drag it into Keynote, Pages or Word. The equation keeps its LaTeX inside, so you can edit it later.</p>
            <ul className="ticks">
              <li>PDF, SVG, PNG, MathML and more</li>
              <li>A history of every equation, and a library for the ones you reuse</li>
              <li>Opens equations made with LaTeXiT</li>
            </ul>
          </div>
        </section>

        <section className="band stack" id="tex" style={{ gap: 40 }}>
          <div className="stack">
            <h2>Install as much of TeX Live as you need</h2>
            <p className="lead">TeXsuite itself is about 12 MB. TeX comes from CTAN during set-up, in one of three sizes.</p>
          </div>
          <Picker />
        </section>

        <section aria-labelledby="why">
          <div className="band" style={{ paddingBottom: 40 }}><h2 id="why">Installs TeX without disturbing your Mac</h2></div>
          <div className="cells six">{reasons.map(([t, p]) => <div key={t}><h3>{t}</h3><p>{p}</p></div>)}</div>
        </section>

        <section className="band split" style={{ alignItems: "start" }}>
          <div className="stack">
            <h2>New to LaTeX on a Mac?</h2>
            <p className="lead">The guide covers every common way to install it, including MacTeX, BasicTeX and Homebrew, and takes you to your first PDF.</p>
            <div className="actions"><Link className="btn" href="/install-latex-on-mac/">Read the install guide</Link></div>
          </div>
          <div>
            {questions.map((i) => <details className="q" key={i.q}><summary>{i.q}</summary><p>{i.a}</p></details>)}
            <p style={{ marginTop: 20 }}><Link href="/faq/">All questions</Link></p>
          </div>
        </section>
      </div>
    </main>
  );
}
