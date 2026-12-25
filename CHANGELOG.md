# Changelog

## 0.3.0

TeXsuite is now called **TeXquoin**, and its apps have new names too: TeXfolio is
**TeXgalley**, BibStudio is **TeXibid** and TeXset is **TeXsurd**. (0.2.0 was
never released.)

- The apps bring your settings, templates, history and libraries over the first
  time you open them.
- TeX now goes in `/usr/local/texquoin`. TeXquoin doesn't take over what TeXsuite
  installed: move your own files out of `/usr/local/texsuite/texmf-local`, choose
  **More ▸ Remove TeX** in TeXsuite, and drag the old apps to the Trash.
- **Uninstall:** remove TeX, any of the three apps, or everything, from one
  screen. It all goes to the Trash, the links and empty folders go too, and
  documents, settings, libraries and files in `texmf-local` stay. This replaces
  "Remove TeX", which left the apps and an empty folder behind.
- An app that has to be quit first is now named plainly, instead of in a message
  about macOS's TeX folder.

## 0.1.0

The first version: TeX and three apps to use it with, set up in one go.

- **Apps:** TeXfolio for writing, BibStudio for references and TeXset for single
  equations. Choose the ones you want; newer versions already on the Mac are
  left alone.
- **TeX Live, current from the start:** downloaded from the fastest of several
  CTAN mirrors in one of three sizes (Small, Everyday, Everything), with
  hyphenation and fonts for the languages the Mac uses.
- **Checked:** the installer and package list must carry TeX Live's signature,
  or set-up stops.
- **Beside MacTeX:** another TeX stays installed, and stays the default until
  TeXsuite's is complete. Removing TeXsuite's TeX switches back to it.
- **Afterwards:** update packages, install a different set, or move TeX to the
  Trash from the same app.
