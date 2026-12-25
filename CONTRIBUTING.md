# Contributing to TeXquoin

## Setting up

You need macOS 27, Xcode 27 and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
Tools/make-payload.py          # collects the apps named in apps.json
xcodegen generate              # creates TeXquoin.xcodeproj from project.yml
open TeXquoin.xcodeproj
```

An app with no release yet has `"sha256": null` in `apps.json`. Build it from a checkout with
`--local TeXgalley=<folder>`, or leave it out with `--released-only`.

## Where things go

- **`Sources/TeXquoinCore`** is everything without a window: the choice of packages
  (`TeXPlan`), folders and links (`Layout`), TeX Live's installer (`TeXInstaller`),
  signatures (`OpenPGP`) and the three apps (`Payload`).
- **`App`** is the SwiftUI app. `SetupModel` holds the state, `ContentView` the screens.
- **`Sources/texquoin-tool`** runs the core from Terminal, for development.

## Trying it safely

Don't test on your own TeX. A Debug build does everything in an ordinary folder, without
asking for a password:

```bash
APP=build/Build/Products/Debug/TeXquoin.app/Contents/MacOS/TeXquoin
mkdir /tmp/try
$APP --root /tmp/try                                          # click through it
$APP --root /tmp/try --unattended --size small                # or let it run
$APP --root /tmp/try --unattended --size small --stop-after 30
$APP --root /tmp/try --unattended --uninstall                 # into /tmp/try/Trash; --keep-apps for TeX only
$APP --root /tmp/empty --snapshots docs                       # photograph every screen
```

## Rules the code keeps

- **Administrator scripts stay small.** They make and remove folders and links. They never
  delete a folder with something in it, and never run anything that was downloaded.
- **Nothing unsigned is installed.** Changes to `OpenPGP` or `TeXInstaller` need a run
  against a mirror whose package list was altered, and one with its signature missing.
- **Other TeX distributions are left alone** and can be switched back to.
- **Check changes in Light and Dark.** No warnings, Swift 6.

## Releasing

1. In `apps.json`, set each app's `tag`, `asset` and `sha256` to its newest release.
2. In `project.yml`, set `MARKETING_VERSION` and raise `CURRENT_PROJECT_VERSION`.
3. Add a section to `CHANGELOG.md`; preview it with `Tools/release-notes.sh 0.2.0`.
4. Commit and push to `main`, then tag that commit:

   ```bash
   git tag -a v0.2.0 -m "TeXquoin 0.2.0"
   git push origin v0.2.0
   ```

The workflow stops if an app has no release, or if the tag, `project.yml` and the
changelog don't agree.

If GitHub never finds a runner for the job ("not acquired by Runner"), re-run it from the
Actions tab. If that doesn't help, run the workflow's steps from a fresh clone of the tag
and attach the `.zip` and `.zip.sha256` to a release made by hand. Don't re-run the job after that.
