import Link from "next/link";
import { Article, JsonLd, Shot, Stage } from "@/components/parts";
import { articleData, pageMetadata, releases } from "@/lib/site";

const path = "/install-latex-on-mac/";
const title = "How to install LaTeX on a Mac";
const description = "Install LaTeX on macOS step by step with TeXsuite, MacTeX, BasicTeX or Homebrew. Then typeset your first document, add packages and fix common errors.";
export const metadata = pageMetadata(path, title, description);

const first = String.raw`\documentclass{article}
\usepackage{amsmath}
\title{My first document}
\author{Your name}

\begin{document}
\maketitle

\section{Introduction}
LaTeX typesets text and mathematics:
\begin{equation}
  e^{i\pi} + 1 = 0
\end{equation}
\end{document}`;

export default function Page() {
  return (
    <>
      {articleData(path, title, description).map((d) => <JsonLd key={d["@type"]} data={d} />)}
      <Article title={title} lead="macOS doesn’t come with LaTeX. You need a TeX distribution, which does the typesetting, and an editor to write in. Here are the usual ways to get both."
        contents={[["choose", "Choose a distribution"], ["texsuite", "With TeXsuite"], ["mactex", "With MacTeX"], ["basictex", "With BasicTeX"], ["homebrew", "With Homebrew"], ["check", "Check that it works"], ["first", "Your first document"], ["packages", "Add and update packages"], ["errors", "Common problems"], ["remove", "Remove it again"]]}>
        <h2 id="choose">Choose a TeX distribution</h2>
        <p>All of these install TeX Live, the standard TeX system on the Mac. The difference is how much of it you get, and which apps come with it.</p>
        <ul>
          <li><strong>TeXsuite</strong>: 330 MB to 1.9 GB, with an editor, a reference manager and an equation editor. Needs macOS 27 and Apple silicon.</li>
          <li><strong>MacTeX</strong>: 6.4 GB, with all of TeX Live, TeXShop, BibDesk, LaTeXiT and Ghostscript. Runs on macOS 11 and later, on any Mac.</li>
          <li><strong>BasicTeX</strong>: about 140 MB, with no apps. A small start for people who like Terminal.</li>
        </ul>
        <p>For a closer look at the first two, see <Link href="/mactex-alternative/">TeXsuite and MacTeX compared</Link>.</p>

        <h2 id="texsuite">Install LaTeX with TeXsuite</h2>
        <ol>
          <li>Download TeXsuite from <a href={releases}>its releases page</a> and unzip it.</li>
          <li>Open it. TeXsuite isn’t notarized by Apple, so macOS blocks it the first time. Go to <strong>System Settings ▸ Privacy &amp; Security</strong> and click <strong>Open Anyway</strong>.</li>
          <li>Choose your apps and a size of TeX. Everyday suits most papers, theses and slides.</li>
          <li>Click <strong>Install</strong> and enter an administrator’s password when macOS asks.</li>
          <li>Open TeXfolio when it’s done.</li>
        </ol>
        <Stage view="whole"><Shot name="setup" sizes="(max-width: 900px) 84vw, 600px" alt="TeXsuite’s set-up window: TeXfolio, BibStudio and TeXset are selected, with the Everyday size of TeX" /></Stage>

        <h2 id="mactex">Install LaTeX with MacTeX</h2>
        <ol>
          <li>Download <code>MacTeX.pkg</code> from <a href="https://tug.org/mactex/mactex-download.html">the MacTeX download page</a>. It’s 6.4 GB, so allow some time.</li>
          <li>Double-click the package and follow the installer. The MacTeX team says it takes about ten minutes on a recent Mac.</li>
          <li>Open TeXShop from <code>/Applications/TeX</code>.</li>
          <li>Open TeX Live Utility from the same folder to bring your packages up to date.</li>
        </ol>

        <h2 id="basictex">Install LaTeX with BasicTeX</h2>
        <p>BasicTeX is a smaller package from the same team. It can typeset standard documents, but you’ll add more packages yourself, and you’ll need an editor. Get it from <a href="https://tug.org/mactex/morepackages.html">MacTeX’s page of smaller packages</a>.</p>

        <h2 id="homebrew">Install LaTeX with Homebrew</h2>
        <p>If you already use <a href="https://brew.sh">Homebrew</a>, it can download and install MacTeX or BasicTeX for you. Choose one:</p>
        <pre><code>{"brew install --cask mactex      # everything\nbrew install --cask basictex    # the small one"}</code></pre>

        <h2 id="check">Check that LaTeX works</h2>
        <p>Open a new Terminal window and run:</p>
        <pre><code>{"pdflatex --version"}</code></pre>
        <p>The first line should name pdfTeX and your TeX Live year. To see which installation is in use, run <code>which pdflatex</code>. The usual answer is <code>/Library/TeX/texbin/pdflatex</code>, a link that points to your current TeX.</p>

        <h2 id="first">Typeset your first LaTeX document</h2>
        <p>Create a new document in your editor, paste this in and save it as <code>first.tex</code>:</p>
        <pre><code>{first}</code></pre>
        <p>In TeXfolio or TeXShop, press <strong>⌘T</strong> to typeset. The PDF appears beside your source, or in its own window. In Terminal, run this in the folder with your file:</p>
        <pre><code>{"pdflatex first.tex\nopen first.pdf"}</code></pre>

        <h2 id="packages">Add and update LaTeX packages</h2>
        <p><code>tlmgr</code> is TeX Live’s package manager. This adds a package, then updates everything you have:</p>
        <pre><code>{"tlmgr install siunitx\ntlmgr update --self --all"}</code></pre>
        <p>With TeXsuite’s TeX that’s all you need. With MacTeX and BasicTeX, put <code>sudo</code> in front, because their folders belong to the system. MacTeX users can use TeX Live Utility instead.</p>

        <h2 id="errors">Common LaTeX problems on a Mac</h2>
        <h3>“command not found: pdflatex”</h3>
        <p>Terminal windows that were open before you installed TeX don’t know about it yet. Open a new one. If it still fails, check that <code>/Library/TeX/texbin</code> exists.</p>
        <h3>“File ‘something.sty’ not found”</h3>
        <p>Your installation is missing a package. Find out which one contains the file, then install it:</p>
        <pre><code>{"tlmgr search --global --file /cleveref.sty\ntlmgr install cleveref"}</code></pre>
        <h3>Citations show as [?]</h3>
        <p>Run BibTeX or Biber, then typeset twice more. <code>latexmk -pdf paper.tex</code> does all of that in the right order.</p>
        <h3>An editor can’t find TeX</h3>
        <p>In the editor’s settings, set the path to TeX to <code>/Library/TeX/texbin</code>.</p>

        <h2 id="remove">Remove LaTeX from your Mac</h2>
        <p><strong>TeXsuite:</strong> open it and choose <strong>More ▸ Remove TeX</strong>, then drag the apps you don’t want to the Trash.</p>
        <p><strong>MacTeX:</strong> follow the instructions on <a href="https://tug.org/mactex/">the MacTeX site</a>. Its TeX is in <code>/usr/local/texlive</code> and its apps are in <code>/Applications/TeX</code>.</p>
        <p>More questions? See the <Link href="/faq/">TeXsuite FAQ</Link>.</p>
      </Article>
    </>
  );
}
