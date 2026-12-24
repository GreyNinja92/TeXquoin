import Link from "next/link";
import { Article, JsonLd } from "@/components/parts";
import { articleData, pageMetadata } from "@/lib/site";

const path = "/mactex-alternative/";
const title = "A MacTeX alternative for macOS 27";
const description = "TeXsuite and MacTeX compared: download size, included apps, Ghostscript, supported Macs and updates. Which TeX distribution for Mac suits you, and how to use both.";
export const metadata = pageMetadata(path, "MacTeX alternative: TeXsuite and MacTeX compared", description);

const rows: [string, string, string][] = [
  ["Made by", "An independent open-source project, at version 0.1", "The TeX Users Group’s MacTeX working group"],
  ["TeX system", "TeX Live", "TeX Live"],
  ["Download", "About 330 MB, 780 MB or 1.9 GB, depending on the size you choose", "6.4 GB"],
  ["TeX documentation", "Not installed; texdoc opens it online in Everyday and Everything", "Installed"],
  ["Editor", "TeXfolio", "TeXShop"],
  ["References", "BibStudio", "BibDesk"],
  ["Equations", "TeXset", "LaTeXiT"],
  ["Package updates", "In TeXsuite, or with tlmgr in Terminal", "In TeX Live Utility, or with tlmgr in Terminal"],
  ["Ghostscript", "Not included", "Included"],
  ["ConTeXt", "In the Everything size", "Removed from the 2026 installer; can be added back with TeX Live Utility"],
  ["macOS", "macOS 27 or later", "macOS 11 or later"],
  ["Macs", "Apple silicon", "Apple silicon and Intel"],
  ["Notarized by Apple", "No; you confirm it once in System Settings", "Yes"],
  ["Price", "Free", "Free"],
];

export default function Page() {
  return (
    <>
      {articleData(path, title, description).map((d) => <JsonLd key={d["@type"]} data={d} />)}
      <Article title={title} lead="MacTeX and TeXsuite both give your Mac TeX Live. They differ in how much they download, the apps they bring and the Macs they support."
        contents={[["short", "The short answer"], ["compare", "Side by side"], ["mactex", "When MacTeX is better"], ["texsuite", "When TeXsuite is better"], ["both", "Using both"], ["switch", "Moving from MacTeX"], ["sources", "Sources"]]}>
        <h2 id="short">The short answer</h2>
        <p><strong>Choose TeXsuite</strong> if your Mac has Apple silicon and macOS 27, and you want a smaller download with new, native apps.</p>
        <p><strong>Choose MacTeX</strong> if you have an Intel Mac or an earlier macOS, need Ghostscript or offline documentation, or want the long-established option. TeXsuite is new, and MacTeX is a very good distribution.</p>
        <p>Your documents work with either, because both use TeX Live. A document that needs a package outside TeXsuite’s smaller sizes will ask for it, and you can add it with one command.</p>

        <h2 id="compare">TeXsuite and MacTeX side by side</h2>
        <table className="compare">
          <thead><tr><th scope="col"><span className="soft">Feature</span></th><th scope="col">TeXsuite 0.1</th><th scope="col">MacTeX 2026</th></tr></thead>
          <tbody>{rows.map(([name, ours, theirs]) => <tr key={name}><th scope="row">{name}</th><td data-l="TeXsuite">{ours}</td><td data-l="MacTeX">{theirs}</td></tr>)}</tbody>
        </table>

        <h2 id="mactex">When MacTeX is the better choice</h2>
        <ul>
          <li><strong>Your Mac isn’t on macOS 27, or has an Intel processor.</strong> MacTeX supports both kinds of Mac from macOS 11 onwards. TeXsuite doesn’t.</li>
          <li><strong>You work with EPS files or PostScript.</strong> MacTeX includes Ghostscript. With TeXsuite you’d install it separately, for example with Homebrew.</li>
          <li><strong>You need everything offline.</strong> MacTeX installs the manuals too, so <code>texdoc</code> works without a connection.</li>
          <li><strong>Your organisation only allows notarized software.</strong> MacTeX is signed and notarized. TeXsuite isn’t.</li>
          <li><strong>You rely on it for a deadline.</strong> MacTeX has been used for many years. TeXsuite is an early release.</li>
        </ul>

        <h2 id="texsuite">When TeXsuite is the better choice</h2>
        <ul>
          <li><strong>You’d rather not download 6.4 GB.</strong> The Everyday size covers papers, theses and slides in about 780 MB, and takes about 1.9 GB on disk.</li>
          <li><strong>You want apps designed for today’s macOS.</strong> TeXfolio, BibStudio and TeXset are written for macOS 27, in the spirit of TeXShop, BibDesk and LaTeXiT.</li>
          <li><strong>You want current packages at once.</strong> TeXsuite downloads packages from CTAN when you install, so there’s no first round of updates to do.</li>
          <li><strong>You don’t want to type sudo.</strong> The TeX folder belongs to you, so adding packages needs no administrator password.</li>
        </ul>

        <h2 id="both">Using TeXsuite and MacTeX together</h2>
        <p>You don’t have to choose. TeXsuite leaves MacTeX where it is, in <code>/usr/local/texlive</code>, and puts its own TeX in <code>/usr/local/texsuite</code>. There are two ways to combine them:</p>
        <ul>
          <li><strong>Keep MacTeX’s TeX</strong> and only add TeXfolio, BibStudio and TeXset. That takes a few megabytes.</li>
          <li><strong>Install TeXsuite’s TeX beside it.</strong> MacTeX remains the default until the new TeX is complete. If you remove TeXsuite’s TeX later, MacTeX becomes the default again.</li>
        </ul>

        <h2 id="switch">Moving your work from MacTeX</h2>
        <h3>Documents</h3>
        <p>Your <code>.tex</code> files open in TeXfolio as they are. It understands TeXShop’s <code>% !TEX</code> lines, themes and macros.</p>
        <h3>References</h3>
        <p>BibStudio opens the same <code>.bib</code> file as BibDesk, including linked files and groups. There’s nothing to import, and you can go back at any time.</p>
        <h3>Equations</h3>
        <p>TeXset offers to import LaTeXiT’s history, library and settings the first time you open it. It never changes LaTeXiT’s files.</p>
        <h3>Your own classes and styles</h3>
        <p>Put them in <code>~/Library/texmf</code>, which every TeX Live on your Mac reads, or in <code>/usr/local/texsuite/texmf-local</code>.</p>

        <h2 id="sources">Sources</h2>
        <p>MacTeX’s details come from the <a href="https://tug.org/mactex/">MacTeX home page</a> and its <a href="https://tug.org/mactex/mactex-download.html">download page</a>, read on 24 December 2026. TeXsuite isn’t affiliated with MacTeX or the TeX Users Group.</p>
        <p>Next: <Link href="/install-latex-on-mac/">how to install LaTeX on a Mac</Link>, whichever you choose.</p>
      </Article>
    </>
  );
}
