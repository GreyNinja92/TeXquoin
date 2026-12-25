#!/usr/bin/env python3
"""Collects the apps TeXquoin carries into App/Payload.

Each app comes from the GitHub release named in apps.json and must match its SHA-256 there.
While an app has no release yet, build it from a local checkout instead:

    Tools/make-payload.py --local TeXgalley=../texshop-modern

A build from a checkout uses its last commit, not uncommitted changes.
"""
import argparse, hashlib, json, pathlib, plistlib, shutil, subprocess, sys, tempfile, urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
PAYLOAD = ROOT / "App/Payload"


def run(*command, **options):
    return subprocess.run([str(c) for c in command], check=True, **options)


def from_release(app, work):
    if not app["sha256"]:
        sys.exit(f"{app['name']} has no release in apps.json yet. Use --local {app['name']}=<folder>.")
    url = f"https://github.com/{app['repository']}/releases/download/{app['tag']}/{app['asset']}"
    archive = work / "download.zip"
    with urllib.request.urlopen(url, timeout=120) as response:
        archive.write_bytes(response.read())
    found = hashlib.sha256(archive.read_bytes()).hexdigest()
    if found != app["sha256"]:
        sys.exit(f"{app['name']}: {url} has SHA-256 {found}, not the one in apps.json.")
    run("ditto", "-x", "-k", archive, work / "unpacked")
    return work / "unpacked" / f"{app['name']}.app"


def from_checkout(app, folder, work):
    name, source = app["name"], work / "source"
    run("git", "clone", "--quiet", "--depth", "1", pathlib.Path(folder).resolve().as_uri(), source)
    run("xcodegen", "generate", "--quiet", cwd=source)
    log = subprocess.run(["xcodebuild", "-project", f"{name}.xcodeproj", "-scheme", name, "-configuration", "Release", "-derivedDataPath",
                          str(work / "derived"), "CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO", "build"], cwd=source, capture_output=True, text=True)
    if log.returncode:
        sys.exit(log.stdout[-3000:] + log.stderr[-1000:])
    return work / "derived/Build/Products/Release" / f"{name}.app"


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--local", action="append", default=[], metavar="NAME=FOLDER")
    parser.add_argument("--released-only", action="store_true", help="leave out apps with no release yet, to try the build (never for a release)")
    options = parser.parse_args()
    local = dict(item.split("=", 1) for item in options.local)
    apps = json.loads((ROOT / "apps.json").read_text())
    if options.released_only:
        apps = [a for a in apps if a["sha256"] or a["name"] in local]
    if unknown := set(local) - {a["name"] for a in apps}:
        sys.exit(f"Not in apps.json: {', '.join(unknown)}")

    PAYLOAD.mkdir(parents=True, exist_ok=True)
    for old in PAYLOAD.iterdir():
        old.unlink()
    entries = []
    for app in apps:
        name = app["name"]
        with tempfile.TemporaryDirectory(prefix="texquoin-payload-") as folder:
            work = pathlib.Path(folder)
            bundle = from_checkout(app, local[name], work) if name in local else from_release(app, work)
            run("codesign", "--verify", "--deep", "--strict", bundle)
            entitlements = run("codesign", "-d", "--entitlements", "-", bundle, capture_output=True, text=True).stdout
            if "get-task-allow" in entitlements:
                print(f"note: {name} is signed with get-task-allow, which lets debuggers attach to it.")
            info = plistlib.loads((bundle / "Contents/Info.plist").read_bytes())
            if info["CFBundleIdentifier"] != app["bundleID"]:
                sys.exit(f"{name} has the identifier {info['CFBundleIdentifier']}, not {app['bundleID']}.")
            version = info["CFBundleShortVersionString"]
            if app["tag"] != f"v{version}":
                sys.exit(f"{name} is version {version}, but apps.json has {app['tag']}.")
            archive = PAYLOAD / f"{name}.zip"
            archive.unlink(missing_ok=True)
            run("ditto", "-c", "-k", "--keepParent", bundle, archive)
            run("sips", "-s", "format", "png", "-Z", "256", bundle / "Contents/Resources/AppIcon.icns", "--out", PAYLOAD / f"{name}.png", stdout=subprocess.DEVNULL)
            entries.append({"name": name, "bundleID": app["bundleID"], "version": version, "archive": archive.name,
                            "sha256": hashlib.sha256(archive.read_bytes()).hexdigest(), "summary": app["summary"],
                            "source": f"https://github.com/{app['repository']}", "licence": app["licence"]})
            print(f"{name} {version} ({'built from ' + local[name] if name in local else 'release ' + app['tag']}, {archive.stat().st_size / 1e6:.1f} MB)")
    (PAYLOAD / "payload.json").write_text(json.dumps(entries, indent=2, ensure_ascii=False) + "\n")


main()
