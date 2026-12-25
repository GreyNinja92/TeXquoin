<p align="center">
  <img src="App/Assets.xcassets/AppIcon.appiconset/icon_256x256.png" width="128" height="128" alt="TeXquoin icon">
</p>

<h1 align="center">TeXquoin</h1>

<p align="center">
  A TeX distribution for macOS: TeX Live and three modern apps, set up in one go.
</p>

<p align="center">
  <a href="https://texquoin.amplify.app">Website</a> ·
  <a href="https://texquoin.amplify.app/install-latex-on-mac/">Install guide</a> ·
  <a href="https://texquoin.amplify.app/mactex-alternative/">Compared with MacTeX</a> ·
  <a href="https://texquoin.amplify.app/faq/">FAQ</a>
</p>

<p align="center">
  <img src="docs/screenshot.png" width="720" alt="The TeXquoin window, with the three apps and three sizes of TeX to choose from">
</p>

TeXquoin is a small app that sets up everything you need to write with LaTeX on a Mac:

| | |
| --- | --- |
| **[TeXgalley](https://github.com/GreyNinja92/TeXgalley)** | Write LaTeX and see it typeset |
| **[TeXibid](https://github.com/GreyNinja92/TeXibid)** | Keep your references in order |
| **[TeXsurd](https://github.com/GreyNinja92/TeXsurd)** | Typeset one equation for any app |
| **[TeX Live](https://tug.org/texlive/)** | The TeX system itself, downloaded fresh from CTAN |

The apps are inside TeXquoin. TeX is downloaded during set-up, so it is current from
the first day, and you choose how much of it you want.

> **Status:** early (0.3). See [Limits](#limits) before you rely on it.

## Install

Requires macOS 27 on a Mac with Apple silicon, and an internet connection.

1. Download TeXquoin from [Releases](https://github.com/GreyNinja92/TeXquoin/releases) and unzip it.
2. Open it. TeXquoin isn't notarized by Apple, so macOS blocks it the first time: go to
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

It stays where it is. You can keep using it and only add the apps, or install TeXquoin's
TeX beside it. In that case your MacTeX remains the default until the new TeX is
complete, and becomes the default again if you remove TeXquoin's.

## What it changes on your Mac

- `/usr/local/texquoin/<year>` holds TeX, and belongs to you rather than to the system.
- `/usr/local/texquoin/texmf-local` is for your own classes and styles. If you
  put anything in it, it is never removed.
- `/Library/TeX` gets an entry for this TeX, in the layout MacTeX uses, so other
  TeX apps find it at `/Library/TeX/texbin`.
- `/etc/paths.d/TeX` and `/etc/manpaths.d/TeX` are added if missing, so Terminal finds TeX.
- The apps go in `/Applications`, or in your own Applications folder if you can't
  write to the shared one.

macOS asks for an administrator's password to make the folder and the links. Nothing that
is downloaded runs as an administrator.

## Uninstalling

Open TeXquoin, click **Uninstall…** and tick what should go: TeX, any of the three apps, or
all of it. It's also in the **TeXquoin** menu. Removing TeX needs an administrator's password.

- Everything goes to the Trash. Empty the Trash to free the space.
- The links in `/Library/TeX` and `/etc` go too, and a TeX you had before, such as MacTeX, is
  the default again.
- Your documents, the apps' settings and libraries, and any files of yours in
  `/usr/local/texquoin/texmf-local` stay.
- If you cancel the password prompt, nothing is removed.
- When everything is gone, TeXquoin offers to move itself to the Trash.

## How downloads are checked

TeXquoin carries TeX Live's public key and checks its signature on the installer before
running it, and on the package list before any package is installed. Every package must
then match its checksum in that list. If a mirror's list is changed, unsigned or doesn't
match, set-up stops. The three apps must match the checksums recorded when TeXquoin was built.

## Limits

- **Not notarized.** The app is signed ad hoc, hence the extra step on first opening.
- **No Ghostscript**, which TeX Live doesn't include for the Mac. TeXsurd needs it for EPS
  and for PDF with outlined text. MacTeX and Homebrew have it.
- **No ConTeXt** in Small and Everyday. TeXgalley lists it as an engine; install
  Everything to use it.
- **An interrupted download starts again** from the beginning.
- **A new yearly TeX Live** is a new installation, not an update.
- **Apps aren't updated online.** TeXquoin installs the versions it carries. Each app
  can tell you when there is a newer one.

## Building

```bash
brew install xcodegen
Tools/make-payload.py          # collects the three apps
xcodegen generate
xcodebuild -project TeXquoin.xcodeproj -scheme TeXquoin -derivedDataPath build build
```

See [CONTRIBUTING.md](CONTRIBUTING.md) for how to try set-up in an ordinary folder.

## Licence

TeXquoin is under the [BSD 3-Clause licence](LICENSE). The apps and TeX Live have their
own; see [NOTICES.md](NOTICES.md). TeXquoin isn't affiliated with the TeX Users Group.
