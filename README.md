<p align="center">
  <img src="App/Assets.xcassets/AppIcon.appiconset/icon_256x256.png" width="128" height="128" alt="TeXsuite icon">
</p>

<h1 align="center">TeXsuite</h1>

<p align="center">
  A TeX distribution for macOS: TeX Live and three modern apps, set up in one go.
</p>

<p align="center">
  <a href="https://texsuite.amplify.app">Website</a> ·
  <a href="https://texsuite.amplify.app/install-latex-on-mac/">Install guide</a> ·
  <a href="https://texsuite.amplify.app/mactex-alternative/">Compared with MacTeX</a> ·
  <a href="https://texsuite.amplify.app/faq/">FAQ</a>
</p>

<p align="center">
  <img src="docs/screenshot.png" width="720" alt="The TeXsuite window, with the three apps and three sizes of TeX to choose from">
</p>

TeXsuite is a small app that sets up everything you need to write with LaTeX on a Mac:

| | |
| --- | --- |
| **[TeXfolio](https://github.com/GreyNinja92/TeXfolio)** | Write LaTeX and see it typeset |
| **[BibStudio](https://github.com/GreyNinja92/BibStudio)** | Keep your references in order |
| **[TeXset](https://github.com/GreyNinja92/TeXset)** | Typeset one equation for any app |
| **[TeX Live](https://tug.org/texlive/)** | The TeX system itself, downloaded fresh from CTAN |

The apps are inside TeXsuite. TeX is downloaded during set-up, so it is current from
the first day, and you choose how much of it you want.

> **Status:** early (0.2). See [Limits](#limits) before you rely on it.

## Install

Requires macOS 27 on a Mac with Apple silicon, and an internet connection.

1. Download TeXsuite from [Releases](https://github.com/GreyNinja92/TeXsuite/releases) and unzip it.
2. Open it. TeXsuite isn't notarized by Apple, so macOS blocks it the first time: go to
   **System Settings ▸ Privacy & Security** and click **Open Anyway**.
3. Choose your apps and a size of TeX, and click **Install**.

| Size | Download | On disk | What's in it |
| --- | --- | --- | --- |
| Small | 330 MB | 1 GB | LaTeX, XeLaTeX, LuaLaTeX, Biber and latexmk, with a few journal classes |
| **Everyday** | 780 MB | 1.9 GB | Adds the recommended and extra LaTeX packages, fonts, TikZ, Beamer, science, publishers' classes |
| Everything | 1.9 GB | 5.4 GB | Every package in TeX Live |

Sizes are approximate. TeX's own documentation isn't included; in Everyday and
Everything, `texdoc` opens it online.
In Small and Everyday, support for the languages in your Mac's settings is added.

To add a package later, use `tlmgr install <package>` in Terminal. It needs no `sudo`.

## If you already have MacTeX

It stays where it is. You can keep using it and only add the apps, or install TeXsuite's
TeX beside it. In that case your MacTeX remains the default until the new TeX is
complete, and becomes the default again if you remove TeXsuite's.

## What it changes on your Mac

- `/usr/local/texsuite/<year>` holds TeX, and belongs to you rather than to the system.
- `/usr/local/texsuite/texmf-local` is for your own classes and styles. If you
  put anything in it, it is never removed.
- `/Library/TeX` gets an entry for this TeX, in the layout MacTeX uses, so other
  TeX apps find it at `/Library/TeX/texbin`.
- `/etc/paths.d/TeX` and `/etc/manpaths.d/TeX` are added if missing, so Terminal finds TeX.
- The apps go in `/Applications`, or in your own Applications folder if you can't
  write to the shared one.

macOS asks for an administrator's password to make the folder and the links. Nothing that
is downloaded runs as an administrator.

## Uninstalling

Open TeXsuite, click **Uninstall…** and tick what should go: TeX, any of the three apps, or
all of it. It's also in the **TeXsuite** menu. Removing TeX needs an administrator's password.

- Everything goes to the Trash. Empty the Trash to free the space.
- The links in `/Library/TeX` and `/etc` go too, and a TeX you had before, such as MacTeX, is
  the default again.
- Your documents, the apps' settings and libraries, and any files of yours in
  `/usr/local/texsuite/texmf-local` stay.
- If you cancel the password prompt, nothing is removed.
- When everything is gone, TeXsuite offers to move itself to the Trash.

## How downloads are checked

TeXsuite carries TeX Live's public key and checks its signature on the installer before
running it, and on the package list before any package is installed. Every package must
then match its checksum in that list. If a mirror's list is changed, unsigned or doesn't
match, set-up stops. The three apps must match the checksums recorded when TeXsuite was built.

## Limits

- **Not notarized.** The app is signed ad hoc, hence the extra step on first opening.
- **No Ghostscript**, which TeX Live doesn't include for the Mac. TeXset needs it for EPS
  and for PDF with outlined text. MacTeX and Homebrew have it.
- **No ConTeXt** in Small and Everyday. TeXfolio lists it as an engine; install
  Everything to use it.
- **An interrupted download starts again** from the beginning.
- **A new yearly TeX Live** is a new installation, not an update.
- **Apps aren't updated online.** TeXsuite installs the versions it carries. Each app
  can tell you when there is a newer one.

## Building

```bash
brew install xcodegen
Tools/make-payload.py          # collects the three apps
xcodegen generate
xcodebuild -project TeXsuite.xcodeproj -scheme TeXsuite -derivedDataPath build build
```

See [CONTRIBUTING.md](CONTRIBUTING.md) for how to try set-up in an ordinary folder.

## Licence

TeXsuite is under the [BSD 3-Clause licence](LICENSE). The apps and TeX Live have their
own; see [NOTICES.md](NOTICES.md). TeXsuite isn't affiliated with the TeX Users Group.
