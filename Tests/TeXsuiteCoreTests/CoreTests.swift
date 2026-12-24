import CryptoKit
import Foundation
import Testing
@testable import TeXsuiteCore

private func fixture(_ name: String) throws -> Data {
    try Data(contentsOf: #require(Bundle.module.url(forResource: "Fixtures/" + name, withExtension: nil)))
}

/// A folder of its own for each test, taken away afterwards.
private func inFolder<T>(_ body: (URL) async throws -> T) async throws -> T {
    let url = FileManager.default.temporaryDirectory.resolvingSymlinksInPath().appendingPathComponent("texsuite-test-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: url) }
    return try await body(url)
}

private func sh(_ script: String) async throws -> Int32 { try await Command.run("/bin/sh", ["-c", script]).status }

@Suite struct SignatureTests {
    @Test func acceptsTeXLivesSignature() throws {
        let key = try OpenPGP.verify(fixture("texlive.tlpdb.sha512"), signature: fixture("texlive.tlpdb.sha512.asc"), keys: TeXLiveSignature.keys())
        #expect(key.id == "4CE1877E19438C70")
        #expect(try TeXLiveSignature.keys().first?.fingerprint == TeXLiveSignature.fingerprint)
    }

    @Test func refusesAChangedFile() throws {
        var file = try fixture("texlive.tlpdb.sha512")
        file[0] ^= 1
        #expect(throws: OpenPGP.Failure.badSignature) {
            try OpenPGP.verify(file, signature: fixture("texlive.tlpdb.sha512.asc"), keys: TeXLiveSignature.keys())
        }
    }

    @Test func refusesAnUnknownKeyAndRubbish() throws {
        let file = try fixture("texlive.tlpdb.sha512"), signature = try fixture("texlive.tlpdb.sha512.asc")
        #expect(throws: OpenPGP.Failure.unknownKey("4CE1877E19438C70")) { try OpenPGP.verify(file, signature: signature, keys: []) }
        #expect(throws: OpenPGP.Failure.self) { try OpenPGP.verify(file, signature: Data("hello".utf8), keys: TeXLiveSignature.keys()) }
        // Every way of cutting the signature short must fail, not crash.
        let raw = try OpenPGP.dearmored(signature)
        for n in stride(from: 0, to: raw.count, by: 7) {
            #expect(throws: OpenPGP.Failure.self) { try OpenPGP.verify(file, signature: raw.prefix(n), keys: TeXLiveSignature.keys()) }
        }
    }

    @Test func checksumMustMatchToo() throws {
        #expect(throws: OpenPGP.Failure.badSignature) {
            try TeXLiveSignature.check(Data("not the database".utf8), checksum: fixture("texlive.tlpdb.sha512"), signature: fixture("texlive.tlpdb.sha512.asc"))
        }
    }

    @Test func standsInForGPG() async throws {
        try await inFolder { folder in
            let file = folder.appendingPathComponent("a.sha512"), signature = folder.appendingPathComponent("a.asc")
            let status = folder.appendingPathComponent("status"), log = folder.appendingPathComponent("log")
            try fixture("texlive.tlpdb.sha512").write(to: file)
            try fixture("texlive.tlpdb.sha512.asc").write(to: signature)
            let arguments = ["--homedir", "/x", "--lock-never", "--status-file", status.path, "--verify", signature.path, file.path]
            let environment = [TeXLiveSignature.logVariable: log.path]
            #expect(TeXLiveSignature.runAsGPG(["--version"]) == 0)
            #expect(TeXLiveSignature.runAsGPG(arguments, environment: environment) == 0)
            #expect(try String(contentsOf: status, encoding: .utf8).contains("GOODSIG"))
            #expect(try String(contentsOf: log, encoding: .utf8).contains("texlive.tlpdb"))

            try FileManager.default.removeItem(at: log)
            try Data("0000  texlive.tlpdb\n".utf8).write(to: file)
            #expect(TeXLiveSignature.runAsGPG(arguments, environment: environment) != 0)
            let answer = try String(contentsOf: status, encoding: .utf8)
            #expect(!answer.contains("GOODSIG") && !answer.contains("NO_PUBKEY"))      // TeX Live ignores NO_PUBKEY
            #expect(!FileManager.default.fileExists(atPath: log.path))
        }
    }
}

@Suite struct PlanTests {
    let layout = Layout(root: URL(fileURLWithPath: "/tmp/try"))

    @Test func profiles() {
        let everyday = TeXPlan(size: .everyday, languages: ["collection-langgreek"], usesLetterPaper: true).profile(layout, year: 2026)
        #expect(everyday.hasPrefix("selected_scheme scheme-custom\n"))
        #expect(everyday.contains("TEXDIR /tmp/try/usr/local/texsuite/2026\n"))
        #expect(everyday.contains("collection-langgreek 1") && everyday.contains("instopt_letter 1"))
        #expect(everyday.contains("instopt_adjustpath 0"))
        #expect(TeXPlan(size: .full).profile(layout, year: 2026).hasPrefix("selected_scheme scheme-full\n"))
        #expect(!TeXPlan(size: .small).profile(layout, year: 2026).contains("collection-"))
    }

    @Test func languagesFollowTheMac() {
        #expect(TeXPlan.languages(for: ["en-GB", "ru-RU", "ja-JP"]) == ["collection-langcyrillic", "collection-langjapanese"])
        #expect(TeXPlan.languages(for: ["en-IN", "hi-IN"]) == ["collection-langother"])
        #expect(TeXPlan.languages(for: ["en-US", "de"]) == [])
        #expect(TeXPlan(size: .small, languages: ["collection-langgreek"]).additions.contains("collection-langgreek"))
    }

    @Test func readsProgress() throws {
        let a = try #require(TeXProgress("Installing [1811/3887, time/total: 01:14/02:16]: koma-script-sfs [4k]"))
        #expect(a.index == 1811 && a.total == 3887 && a.package == "koma-script-sfs" && a.kilobytes == 4 && a.remaining == .seconds(62))
        let b = try #require(TeXProgress("[ 3/12, 00:01/00:09] install: acmart [340k]"))
        #expect(b.index == 3 && b.total == 12 && b.package == "acmart" && b.kilobytes == 340)
        let c = try #require(TeXProgress("Installing [0001/3887, time/total: ??:??/??:??]: hyphen-base [22k]"))
        #expect(c.remaining == nil)
        #expect(TeXProgress("running mktexlsr ...") == nil)
        #expect(TeXInstaller.year(inRelease: "TeX Live (https://tug.org/texlive) version 2026\n") == 2026)
    }
}

@Suite struct FailureTests {
    @Test func saysWhatWentWrong() {
        func kind(_ line: String) -> String {
            switch TeXInstaller.failure("stopped", tail: ["Loading …", line]) {
            case .unverified: "unverified"
            case .newRelease: "new release"
            case .failed(let what, let tail): "\(what) \(tail.count)"
            default: "other"
            }
        }
        // As install-tl and tlmgr print them.
        #expect(kind("install-tl: checksum error when downloading /tmp/x from http://example.org/tlpkg/texlive.tlpdb: d") == "unverified")
        #expect(kind("tlmgr: signature verification error of /tmp/x from https://example.org") == "unverified")
        #expect(kind("tlmgr: Local TeX Live (2026) is older than remote repository (2027).") == "new release")
        #expect(kind("No space left on device") == "stopped 2")
    }
}

/// Puts a pretend TeX where TeXsuite installs its own.
private func fakeTeX(_ bin: URL) throws {
    try FileManager.default.createDirectory(at: bin, withIntermediateDirectories: true)
    for name in ["pdflatex", "tlmgr"] {
        try Data("#!/bin/sh\n".utf8).write(to: bin.appendingPathComponent(name))
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: bin.appendingPathComponent(name).path)
    }
    let root = bin.deletingLastPathComponent().deletingLastPathComponent()
    let year = root.lastPathComponent
    try Data("TeX Live (https://tug.org/texlive) version \(year)\n".utf8).write(to: root.appendingPathComponent("release-texlive.txt"))
}

@Suite struct LayoutTests {
    @Test func newMac() async throws {
        try await inFolder { root in
            let layout = Layout(root: root)
            #expect(ExistingTeX.find(layout) == nil)
            #expect(try await sh(layout.prepareScript()) == 0)
            try fakeTeX(layout.bin(2026))
            for _ in 0..<2 { #expect(try await sh(layout.activateScript(year: 2026)) == 0) }      // twice does no harm
            let found = try #require(ExistingTeX.find(layout))
            #expect(found.year == 2026 && found.isTeXsuite)
            #expect(try String(contentsOf: root.appendingPathComponent("etc/paths.d/TeX"), encoding: .utf8) == "/Library/TeX/texbin\n")

            #expect(try await sh(layout.deactivateScript(year: 2026)) == 0)
            #expect(ExistingTeX.find(layout) == nil)
            let left = FileManager.default.enumerator(atPath: root.appendingPathComponent("Library").path)!.allObjects as! [String]
            #expect(Set(left) == ["TeX", "TeX/Distributions", "TeX/Distributions/.DefaultTeX", "TeX/Distributions/Programs", "TeX/Distributions/Programs/texbin"])
            #expect(!FileManager.default.fileExists(atPath: root.appendingPathComponent("etc/paths.d/TeX").path))
            #expect(FileManager.default.isExecutableFile(atPath: layout.bin(2026).appendingPathComponent("tlmgr").path))   // the script never deletes TeX
        }
    }

    /// MacTeX stays installed, and is the default again once TeXsuite's TeX is removed.
    @Test func besideMacTeX() async throws {
        try await inFolder { root in
            let layout = Layout(root: root)
            let fm = FileManager.default
            try fakeTeX(root.appendingPathComponent("usr/local/texlive/2022/bin/universal-darwin"))
            let distributions = root.appendingPathComponent("Library/TeX/Distributions")
            let programs = distributions.appendingPathComponent("TeXLive-2022.texdist/Contents/Programs")
            for folder in [programs, distributions.appendingPathComponent(".DefaultTeX"), distributions.appendingPathComponent("Programs"), root.appendingPathComponent("etc/paths.d")] {
                try fm.createDirectory(at: folder, withIntermediateDirectories: true)
            }
            func link(_ at: String, _ to: String) throws { try fm.createSymbolicLink(atPath: root.appendingPathComponent(at).path, withDestinationPath: to) }
            try link("Library/TeX/Distributions/TeXLive-2022.texdist/Contents/Programs/texbin", "../../../../../../usr/local/texlive/2022/bin/universal-darwin")
            try link("Library/TeX/Distributions/.DefaultTeX/Contents", "../TeXLive-2022.texdist/Contents")
            try link("Library/TeX/Distributions/Programs/texbin", "../.DefaultTeX/Contents/Programs/texbin")
            try link("Library/TeX/texbin", "Distributions/Programs/texbin")
            try Data("/Library/TeX/texbin\n".utf8).write(to: root.appendingPathComponent("etc/paths.d/TeX"))
            #expect(ExistingTeX.find(layout)?.year == 2022)

            _ = try await sh(layout.prepareScript())
            try fakeTeX(layout.bin(2026))
            for _ in 0..<2 { #expect(try await sh(layout.activateScript(year: 2026)) == 0) }
            #expect(ExistingTeX.find(layout)?.year == 2026)

            #expect(try await sh(layout.deactivateScript(year: 2026)) == 0)
            let after = try #require(ExistingTeX.find(layout))
            #expect(after.year == 2022 && !after.isTeXsuite)
            #expect(fm.fileExists(atPath: root.appendingPathComponent("etc/paths.d/TeX").path))
            #expect(!fm.fileExists(atPath: distributions.appendingPathComponent("TeXsuite-2026.texdist").path))
        }
    }

    /// If someone switched back to MacTeX by hand, removing TeXsuite leaves that choice alone.
    @Test func leavesAnotherDefaultAlone() async throws {
        try await inFolder { root in
            let layout = Layout(root: root)
            _ = try await sh(layout.prepareScript())
            try fakeTeX(layout.bin(2026))
            _ = try await sh(layout.activateScript(year: 2026))
            let contents = layout.defaultTeX
            try FileManager.default.removeItem(at: contents)
            try FileManager.default.createSymbolicLink(atPath: contents.path, withDestinationPath: "../Other.texdist/Contents")
            #expect(try await sh(layout.deactivateScript(year: 2026)) == 0)
            #expect(try FileManager.default.destinationOfSymbolicLink(atPath: contents.path) == "../Other.texdist/Contents")
        }
    }

    @Test func refusesALinkForItsFolder() async throws {
        try await inFolder { root in
            let fm = FileManager.default
            try fm.createDirectory(at: root.appendingPathComponent("usr/local"), withIntermediateDirectories: true)
            try fm.createSymbolicLink(atPath: root.appendingPathComponent("usr/local/texsuite").path, withDestinationPath: "/")
            #expect(try await sh(Layout(root: root).prepareScript()) != 0)
        }
    }

    @Test func rootsWithQuotesAndSpaces() async throws {
        try await inFolder { folder in
            let layout = Layout(root: folder.appendingPathComponent("it's a $(touch x) folder"))
            let status = try await sh(layout.prepareScript())
            #expect(status == 0 && FileManager.default.fileExists(atPath: layout.base.path))
        }
    }
}

@Suite struct UninstallerTests {
    private struct Refused: Error {}
    private let run: @Sendable (String) async throws -> Void = { script in
        let status = try await sh(script)
        #expect(status == 0)
    }

    /// Every path under the folder, except what went to the trial's Trash.
    private func paths(_ root: URL) -> Set<String> {
        Set((FileManager.default.enumerator(atPath: root.path)!.allObjects as! [String]).filter { !$0.hasPrefix("Trash") })
    }

    private func install(_ years: [Int], _ layout: Layout) async throws {
        try await run(layout.prepareScript())
        for year in years {
            try fakeTeX(layout.bin(year))
            try await run(layout.activateScript(year: year))
        }
        try FileManager.default.createDirectory(at: layout.local.appendingPathComponent("tex/latex/local"), withIntermediateDirectories: true)
        try Data().write(to: layout.local.appendingPathComponent("ls-R"))
        try Receipt(year: years.last!, plan: TeXPlan(size: .small), installed: Date()).write(layout)
    }

    @Test func leavesNothingBehind() async throws {
        try await inFolder { root in
            let layout = Layout(root: root), uninstaller = Uninstaller(layout: layout)
            try FileManager.default.createDirectory(at: root.appendingPathComponent("usr/local"), withIntermediateDirectories: true)
            #expect(uninstaller.years.isEmpty)
            // An older year is taken away with the newest.
            try await install([2026, 2027], layout)
            #expect(uninstaller.years == [2026, 2027] && !uninstaller.hasOwnFiles && uninstaller.successor == nil)
            try await uninstaller.removeTeX(asAdministrator: run)
            #expect(paths(root) == ["usr", "usr/local", "Library", "etc", "etc/paths.d", "etc/manpaths.d"])
            let trashed = try FileManager.default.contentsOfDirectory(atPath: root.appendingPathComponent("Trash/TeX from TeXsuite").path)
            #expect(Set(trashed) == ["2026", "2027", "receipt.json", "texmf-local"])
            #expect(uninstaller.years.isEmpty)
        }
    }

    @Test func keepsPeoplesOwnFiles() async throws {
        try await inFolder { root in
            let layout = Layout(root: root), uninstaller = Uninstaller(layout: layout)
            try await install([2026], layout)
            let style = layout.local.appendingPathComponent("tex/latex/local/mine.sty")
            try Data("mine".utf8).write(to: style)
            #expect(uninstaller.hasOwnFiles)
            try await uninstaller.removeTeX(asAdministrator: run)
            #expect(try String(contentsOf: style, encoding: .utf8) == "mine")
            #expect(try FileManager.default.contentsOfDirectory(atPath: layout.base.path) == ["texmf-local"])
            #expect(uninstaller.years.isEmpty)
        }
    }

    @Test func refusedPermissionChangesNothing() async throws {
        try await inFolder { root in
            let layout = Layout(root: root), uninstaller = Uninstaller(layout: layout)
            try await install([2026], layout)
            let before = paths(root)
            await #expect(throws: Refused.self) { try await uninstaller.removeTeX { _ in throw Refused() } }
            #expect(paths(root) == before)
            #expect(Receipt.read(layout)?.year == 2026 && ExistingTeX.find(layout)?.isTeXsuite == true)
            #expect(!FileManager.default.fileExists(atPath: root.appendingPathComponent("Trash").path))
        }
    }

    /// Another TeX is the default again, and none of its files or links are touched.
    @Test func goesBackToMacTeX() async throws {
        try await inFolder { root in
            let layout = Layout(root: root), uninstaller = Uninstaller(layout: layout)
            try fakeTeX(root.appendingPathComponent("usr/local/texlive/2025/bin/universal-darwin"))
            func link(_ at: String, _ to: String) throws {
                let url = root.appendingPathComponent(at)
                try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
                try FileManager.default.createSymbolicLink(atPath: url.path, withDestinationPath: to)
            }
            try link("Library/TeX/Distributions/TeXLive-2025.texdist/Contents/Programs/texbin", "../../../../../../usr/local/texlive/2025/bin/universal-darwin")
            try link("Library/TeX/Distributions/.DefaultTeX/Contents", "../TeXLive-2025.texdist/Contents")
            try link("Library/TeX/Distributions/Programs/texbin", "../.DefaultTeX/Contents/Programs/texbin")
            try link("Library/TeX/texbin", "Distributions/Programs/texbin")
            try await install([2026], layout)
            #expect(ExistingTeX.find(layout)?.year == 2026)
            #expect(uninstaller.successor?.year == 2025)
            try await uninstaller.removeTeX(asAdministrator: run)
            #expect(ExistingTeX.find(layout)?.year == 2025 && uninstaller.years.isEmpty)
            #expect(!paths(root).contains { $0.contains("TeXsuite") || $0.contains("texsuite") })
        }
    }

    /// Someone deleted the folder by hand: the links it left still go.
    @Test func clearsLinksToAMissingTeX() async throws {
        try await inFolder { root in
            let layout = Layout(root: root), uninstaller = Uninstaller(layout: layout)
            try await install([2026], layout)
            try FileManager.default.removeItem(at: layout.base)
            #expect(uninstaller.years == [2026])
            try await uninstaller.removeTeX(asAdministrator: run)
            #expect(uninstaller.years.isEmpty && !paths(root).contains("Library/TeX"))
        }
    }

    @Test func removesOnlyItsOwnApps() throws {
        let folder = FileManager.default.temporaryDirectory.resolvingSymlinksInPath().appendingPathComponent("texsuite-test-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let applications = folder.appendingPathComponent("Applications")
        func app(_ name: String, _ id: String) throws {
            let contents = applications.appendingPathComponent("\(name).app/Contents")
            try FileManager.default.createDirectory(at: contents, withIntermediateDirectories: true)
            try (["CFBundleIdentifier": id, "CFBundleShortVersionString": "9.0"] as NSDictionary).write(to: contents.appendingPathComponent("Info.plist"))
        }
        try app("Ours", "dev.ours"); try app("Same", "com.other")
        let entries = [("Ours", "dev.ours"), ("Same", "dev.same"), ("Gone", "dev.gone")].map {
            PayloadApp(name: $0.0, bundleID: $0.1, version: "1.0", archive: "", sha256: "", summary: "", source: "", licence: "")
        }
        try JSONEncoder().encode(entries).write(to: folder.appendingPathComponent("payload.json"))
        let payload = try Payload(folder: folder)
        for entry in entries { try Uninstaller(layout: Layout(root: folder)).remove(entry, of: payload, from: applications) }
        #expect(try FileManager.default.contentsOfDirectory(atPath: applications.path) == ["Same.app"])
        #expect(FileManager.default.fileExists(atPath: folder.appendingPathComponent("Trash/Ours.app").path))
    }
}

@Suite struct PayloadTests {
    /// A small signed app in a zip, like the ones TeXsuite carries.
    private func payload(in folder: URL, version: String = "0.2.0", sign: Bool = true) async throws -> Payload {
        let app = folder.appendingPathComponent("build/Demo.app")
        let macOS = app.appendingPathComponent("Contents/MacOS")
        try FileManager.default.createDirectory(at: macOS, withIntermediateDirectories: true)
        try FileManager.default.copyItem(atPath: "/usr/bin/true", toPath: macOS.appendingPathComponent("Demo").path)
        let info: NSDictionary = ["CFBundleIdentifier": "dev.demo", "CFBundleExecutable": "Demo", "CFBundleShortVersionString": version, "CFBundlePackageType": "APPL"]
        try info.write(to: app.appendingPathComponent("Contents/Info.plist"))
        if sign { #expect(try await Command.run("/usr/bin/codesign", ["-f", "-s", "-", app.path]).status == 0) }
        let archive = folder.appendingPathComponent("Demo.zip")
        #expect(try await Command.run("/usr/bin/ditto", ["-c", "-k", "--keepParent", app.path, archive.path]).status == 0)
        let sum = SHA256.hash(data: try Data(contentsOf: archive)).map { String(format: "%02x", $0) }.joined()
        let entry = PayloadApp(name: "Demo", bundleID: "dev.demo", version: version, archive: "Demo.zip", sha256: sum, summary: "", source: "", licence: "")
        try JSONEncoder().encode([entry]).write(to: folder.appendingPathComponent("payload.json"))
        return try Payload(folder: folder)
    }

    private func version(_ applications: URL) -> String? {
        NSDictionary(contentsOf: applications.appendingPathComponent("Demo.app/Contents/Info.plist"))?["CFBundleShortVersionString"] as? String
    }

    @Test func installsReplacesAndNeverDowngrades() async throws {
        try await inFolder { folder in
            let applications = folder.appendingPathComponent("Applications")
            let old = try await payload(in: folder.appendingPathComponent("a"), version: "0.9.0")
            let new = try await payload(in: folder.appendingPathComponent("b"), version: "0.10.0")
            #expect(old.state(of: old.apps[0], in: applications) == .missing)
            try await old.install(old.apps[0], in: applications)
            #expect(new.state(of: new.apps[0], in: applications) == .older("0.9.0"))
            try await new.install(new.apps[0], in: applications)
            #expect(version(applications) == "0.10.0")
            try await old.install(old.apps[0], in: applications)
            #expect(version(applications) == "0.10.0")
            #expect(try FileManager.default.contentsOfDirectory(atPath: applications.path) == ["Demo.app"])
        }
    }

    @Test func refusesDamagedUnsignedAndForeignApps() async throws {
        try await inFolder { folder in
            let applications = folder.appendingPathComponent("Applications")
            let unsigned = try await payload(in: folder.appendingPathComponent("u"), sign: false)
            // The copied system program keeps Apple's signature, so break the bundle's seal.
            await #expect(throws: Payload.Failure.damaged("Demo")) { try await unsigned.install(unsigned.apps[0], in: applications) }

            var damaged = try await payload(in: folder.appendingPathComponent("d"))
            damaged.apps[0].sha256 = String(repeating: "0", count: 64)
            await #expect(throws: Payload.Failure.damaged("Demo")) { try await damaged.install(damaged.apps[0], in: applications) }

            let good = try await payload(in: folder.appendingPathComponent("g"))
            let foreign = applications.appendingPathComponent("Demo.app/Contents")
            try FileManager.default.createDirectory(at: foreign, withIntermediateDirectories: true)
            try (["CFBundleIdentifier": "com.other"] as NSDictionary).write(to: foreign.appendingPathComponent("Info.plist"))
            await #expect(throws: Payload.Failure.otherApp("Demo")) { try await good.install(good.apps[0], in: applications) }
        }
    }
}

@Suite struct CommandTests {
    @Test func linesAndStatus() async throws {
        let result = try await Command.run("/bin/sh", ["-c", "echo one; echo two >&2; printf three; exit 3"])
        #expect(result.status == 3 && result.tail.count == 3 && result.tail.last == "three")
    }

    @Test func cancellingStopsChildrenToo() async throws {
        try await inFolder { folder in
            let pidFile = folder.appendingPathComponent("pid")
            let task = Task { try await Command.run("/bin/sh", ["-c", "sleep 60 & echo $! > '\(pidFile.path)'; wait"]) }
            while (try? String(contentsOf: pidFile, encoding: .utf8))?.hasSuffix("\n") != true { try await Task.sleep(for: .milliseconds(20)) }
            let child = pid_t(try String(contentsOf: pidFile, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines))!
            task.cancel()
            await #expect(throws: CancellationError.self) { try await task.value }
            try await Task.sleep(for: .milliseconds(200))
            #expect(kill(child, 0) != 0)
        }
    }
}
