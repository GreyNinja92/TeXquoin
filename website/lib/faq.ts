/** Plain text, because the same words go into the page and its structured data. */
export const faq: { group: string; items: { q: string; a: string }[] }[] = [
  {
    group: "The basics",
    items: [
      { q: "What is TeXquoin?", a: "TeXquoin is a free, open-source TeX distribution for macOS. One small app sets up TeX Live, which contains LaTeX, together with three native Mac apps: TeXgalley for writing, TeXibid for references and TeXsurd for single equations." },
      { q: "Is TeXquoin free?", a: "Yes. TeXquoin, TeXgalley and TeXibid are open source under the BSD 3-Clause licence, and TeXsurd is under CeCILL v2. TeX Live is free software too; each of its packages has its own licence." },
      { q: "Is TeXquoin related to MacTeX, TeXstudio or the TeX Users Group?", a: "No. TeXquoin is an independent project. MacTeX is made by the TeX Users Group, and TeXstudio is a separate cross-platform LaTeX editor. TeXquoin downloads the same TeX Live packages that other distributions use." },
      { q: "Which Macs does it run on?", a: "TeXquoin needs macOS 27 and a Mac with Apple silicon. On an Intel Mac or an earlier macOS, use MacTeX, which supports macOS 11 and later on both Intel and Apple silicon." },
      { q: "How finished is it?", a: "TeXquoin is at version 0.3, so treat it as early software. Keep backups of work that matters. Your documents are ordinary .tex and .bib files, so any other TeX set-up can open them." },
    ],
  },
  {
    group: "Installing",
    items: [
      { q: "How much space do I need?", a: "Small is about 330 MB to download and 1 GB on disk. Everyday is about 780 MB and 1.9 GB. Everything is about 1.9 GB and 5.4 GB. Extra language support, chosen from your Mac’s settings, can add to the first two." },
      { q: "Why does macOS block TeXquoin the first time?", a: "TeXquoin isn’t notarized by Apple, so macOS asks you to confirm it. Open it once, then go to System Settings, Privacy & Security, and click Open Anyway." },
      { q: "Why does it ask for an administrator’s password?", a: "To create its folder in /usr/local and the links that let other apps and Terminal find TeX. Nothing that is downloaded runs as an administrator." },
      { q: "Do I need an internet connection?", a: "Yes, during set-up, because TeX is downloaded then. After that, typesetting works offline. If the download is interrupted, it starts again from the beginning." },
      { q: "Is the download checked?", a: "Yes. TeXquoin carries TeX Live’s public key and checks the signature on the installer and on the package list. Every package must then match its checksum in that list, or set-up stops. Updates made in TeXquoin are checked the same way. If you run tlmgr yourself in Terminal, it only checks signatures when GnuPG is installed." },
    ],
  },
  {
    group: "Using it",
    items: [
      { q: "Can I keep MacTeX?", a: "Yes. You can keep MacTeX and only add the three apps, or install TeXquoin’s TeX beside it. MacTeX stays the default until the new TeX is complete, and becomes the default again if you remove TeXquoin’s." },
      { q: "Can I use another LaTeX editor?", a: "Yes. TeX is linked at /Library/TeX/texbin, the same place MacTeX uses, so editors that work with MacTeX look for it there." },
      { q: "How do I add a LaTeX package?", a: "Run tlmgr install followed by the package’s name in Terminal. TeXquoin’s TeX folder belongs to you, so it doesn’t need sudo." },
      { q: "How do I update LaTeX packages?", a: "Open TeXquoin and choose to update, or run tlmgr update --all in Terminal. A new yearly TeX Live is a new installation, not an update." },
      { q: "Does it include Ghostscript?", a: "No, because TeX Live doesn’t include it for the Mac. TeXsurd needs Ghostscript for EPS and for PDF with outlined text. MacTeX includes it, and Homebrew can install it." },
      { q: "How do I remove it?", a: "Open TeXquoin and click Uninstall. Tick TeX, any of the apps, or everything, and it all moves to the Trash. Your documents, settings and the files you keep in texmf-local stay." },
    ],
  },
];
