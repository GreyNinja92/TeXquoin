import Foundation
import Synchronization

/// Fetches TeX Live from CTAN, checks it, and installs it. Runs entirely as the user.
public struct TeXInstaller: Sendable {
    public enum Event: Sendable {
        case step(String)
        case progress(TeXProgress)
        case log(String)
    }

    public enum Failure: Error, LocalizedError {
        case noMirror
        case download(String)
        case notEnoughSpace(neededMB: Int)
        case unverified
        case newRelease
        case failed(String, tail: [String])
        case missingProgram(String)

        public var errorDescription: String? {
            switch self {
            case .noMirror: "No CTAN mirror could be reached. Check your internet connection and try again."
            case .download(let what): "\(what) couldn’t be downloaded. Check your internet connection and try again."
            case .notEnoughSpace(let mb): "There isn’t enough free space. TeX needs about \((Double(mb) / 1000).formatted(.number.precision(.fractionLength(1)))) GB."
            case .unverified: "The mirror’s package list isn’t the one TeX Live signed, so TeXquoin stopped before installing anything from it. Try again to use another mirror."
            case .newRelease: "A new yearly TeX Live is out. Choose More ▸ Install a Different Set to move to it. Your current TeX keeps working until then."
            case .failed(let what, _): what
            case .missingProgram(let name): "TeX Live was installed, but \(name) is missing. Try again."
            }
        }
    }

    public var layout: Layout
    /// The command TeX Live is told to use as `gpg`: this app in its checking mode.
    public var verifier: [String]
    /// A fixed repository, for tests; otherwise a nearby mirror is chosen.
    public var repository: URL?

    public init(layout: Layout, verifier: [String], repository: URL? = nil) {
        (self.layout, self.verifier, self.repository) = (layout, verifier, repository)
    }

    static let path = "systems/texlive/tlnet/"
    /// CTAN's redirector picks a nearby mirror on each request; the others are used if it doesn't answer.
    static let mirrors = ["https://mirror.ctan.org/", "https://mirror.ctan.org/", "https://mirror.ctan.org/", "https://ctan.math.illinois.edu/", "https://ftp.fau.de/ctan/"]

    public static func year(inRelease text: String) -> Int? {
        text.firstMatch(of: /version (20\d\d)/).flatMap { Int($0.1) }
    }

    /// The quickest of a few mirrors, used for the whole run and reached over HTTPS.
    /// Tries again before giving up: a connection often fails for a moment, and a set-up is long.
    public func fastestMirror(log: @escaping @Sendable (String) -> Void = { _ in }) async throws -> URL {
        if let repository { return repository }
        for attempt in 1...3 {
            if attempt > 1 { try await Task.sleep(for: .seconds(attempt * 2)) }
            // Not kept between attempts, so a stuck connection isn't used again.
            let session = URLSession(configuration: .ephemeral)
            defer { session.invalidateAndCancel() }
            let found = await Self.reachable(session, log: log)
            try Task.checkCancellation()
            if let fastest = await Self.quickest(found, session, log: log) { return fastest }
            try Task.checkCancellation()
            // Reachable but slow to send is still better than nothing.
            if attempt == 3, let any = found.first { return any }
        }
        throw Failure.noMirror
    }

    private static func reachable(_ session: URLSession, log: @escaping @Sendable (String) -> Void) async -> Set<URL> {
        await withTaskGroup(of: URL?.self) { group in
            for candidate in mirrors {
                group.addTask {
                    var request = URLRequest(url: URL(string: candidate + path)!, cachePolicy: .reloadIgnoringLocalCacheData)
                    request.httpMethod = "HEAD"
                    request.timeoutInterval = 15
                    do {
                        let (_, response) = try await session.data(for: request)
                        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
                        if status == 200, let url = response.url, url.scheme == "https" { return url }
                        log("\(candidate) answered \(status) at \(response.url?.absoluteString ?? "?")")
                    } catch {
                        if !Task.isCancelled { log("\(candidate) didn’t answer: \(error.localizedDescription)") }
                    }
                    return nil
                }
            }
            var urls: Set<URL> = []
            for await url in group { if let url { urls.insert(url) } }
            return urls
        }
    }

    /// Whichever sends the first megabyte and a half soonest.
    private static func quickest(_ urls: Set<URL>, _ session: URLSession, log: @escaping @Sendable (String) -> Void) async -> URL? {
        await withTaskGroup(of: URL?.self) { group -> URL? in
            for url in urls {
                group.addTask {
                    var request = URLRequest(url: url.appendingPathComponent("install-tl-unx.tar.gz"), cachePolicy: .reloadIgnoringLocalCacheData)
                    request.setValue("bytes=0-1500000", forHTTPHeaderField: "Range")
                    request.timeoutInterval = 20
                    do {
                        let (data, response) = try await session.data(for: request)
                        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
                        if data.count > 1_000_000, [200, 206].contains(status) { return url }
                        log("\(url.host() ?? "?") answered \(status) with \(data.count) bytes")
                    } catch {
                        if !Task.isCancelled { log("\(url.host() ?? "?") stopped sending: \(error.localizedDescription)") }
                    }
                    return nil
                }
            }
            for await url in group { if let url { group.cancelAll(); return url } }
            return nil
        }
    }

    private func fetch(_ name: String, from mirror: URL, _ session: URLSession) async throws -> Data {
        let url = mirror.appendingPathComponent(name)
        if url.isFileURL {
            guard let data = try? Data(contentsOf: url) else { throw Failure.download(name) }
            return data
        }
        do {
            let (data, response) = try await session.data(from: url)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw Failure.download(name) }
            return data
        } catch {
            try Task.checkCancellation()
            throw Failure.download(name)
        }
    }

    private func environment(work: URL, log: URL) -> [String: String] {
        ["PATH": "/usr/bin:/bin:/usr/sbin:/sbin", "HOME": NSHomeDirectory(), "USER": NSUserName(), "LC_ALL": "C", "TMPDIR": work.path,
         "TL_GNUPG": work.appendingPathComponent("gpg").path, TeXLiveSignature.logVariable: log.path]
    }

    /// A private folder with no spaces in its path, holding the script TeX Live calls as `gpg`.
    private func makeWork() throws -> URL {
        let work = FileManager.default.temporaryDirectory.resolvingSymlinksInPath().appendingPathComponent("texquoin-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let command = verifier.map { "'" + $0.replacingOccurrences(of: "'", with: "'\\''") + "'" }.joined(separator: " ")
        let script = work.appendingPathComponent("gpg")
        try Data("#!/bin/sh\nexec \(command) \"$@\"\n".utf8).write(to: script)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: script.path)
        return work
    }

    /// Runs `install-tl` or `tlmgr`, stopping it if packages start arriving before the package
    /// list's signature has been checked: TeX Live itself only notes a missing one in its log.
    private func runTeXLive(_ program: String, _ arguments: [String], environment: [String: String], directory: URL?, log: URL, what: String,
                            event: @escaping @Sendable (Event) -> Void) async throws {
        let unverified = Mutex(false)
        let task = Mutex<Task<Command.Result, Error>?>(nil)
        let running = Task {
            try await Command.run(program, arguments, environment: environment, directory: directory) { line in
                event(.log(line))
                if let progress = TeXProgress(line) {
                    if !FileManager.default.fileExists(atPath: log.path) {
                        unverified.withLock { $0 = true }
                        task.withLock { $0?.cancel() }
                    } else {
                        event(.progress(progress))
                    }
                } else if line.contains("pre-generating all format files") {
                    event(.step("Preparing the TeX engines"))
                }
            }
        }
        task.withLock { $0 = running }
        let result: Command.Result
        do {
            result = try await withTaskCancellationHandler { try await running.value } onCancel: { running.cancel() }
        } catch {
            if unverified.withLock({ $0 }) { throw Failure.unverified }
            throw error
        }
        if unverified.withLock({ $0 }) { throw Failure.unverified }
        guard result.status == 0 else {
            throw Self.failure(what, tail: result.tail)
        }
    }

    /// What went wrong, from the last lines TeX Live printed.
    static func failure(_ what: String, tail: [String]) -> Failure {
        let refusals = ["checksum error when downloading", "signature verification error", "is not signed"]
        if tail.contains(where: { line in refusals.contains { line.contains($0) } }) { return .unverified }
        if tail.contains(where: { $0.contains("is older than remote repository") }) { return .newRelease }
        return .failed(what, tail: tail)
    }

    /// TeX Live's installer, checked and unpacked, and the release it will install.
    public struct Fetched: Sendable {
        public let year: Int
        let mirror: URL
        let work: URL
        var unpacked: URL { work.appendingPathComponent("installer") }
        /// Takes away the temporary files.
        public func discard() { try? FileManager.default.removeItem(at: work) }
    }

    /// Gets TeX Live's own installer and checks its signature. Changes nothing on the Mac.
    public func fetchInstaller(for plan: TeXPlan, event: @escaping @Sendable (Event) -> Void) async throws -> Fetched {
        if let free = try? URL(fileURLWithPath: layout.isSystem ? "/usr/local" : layout.root.path)
            .resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]).volumeAvailableCapacityForImportantUsage,
           free > 0, free < Int64(plan.size.installedMB) * 1_300_000 {
            throw Failure.notEnoughSpace(neededMB: plan.size.installedMB * 13 / 10)
        }
        let session = URLSession(configuration: .ephemeral)
        event(.step("Finding a fast CTAN mirror"))
        let mirror = try await fastestMirror { event(.log($0)) }
        event(.log("Mirror: \(mirror.absoluteString)"))

        event(.step("Checking TeX Live’s signature"))
        let name = "install-tl-unx.tar.gz"
        async let archive = fetch(name, from: mirror, session)
        async let checksum = fetch(name + ".sha512", from: mirror, session)
        async let signature = fetch(name + ".sha512.asc", from: mirror, session)
        let installer = try await archive
        try TeXLiveSignature.check(installer, checksum: try await checksum, signature: try await signature)

        let work = try makeWork()
        do {
            let tarball = work.appendingPathComponent(name), unpacked = work.appendingPathComponent("installer")
            try installer.write(to: tarball)
            try FileManager.default.createDirectory(at: unpacked, withIntermediateDirectories: true)
            guard try await Command.run("/usr/bin/tar", ["xzf", tarball.path, "-C", unpacked.path, "--strip-components", "1"]).status == 0,
                  let release = try? String(contentsOf: unpacked.appendingPathComponent("release-texlive.txt"), encoding: .utf8),
                  let year = Self.year(inRelease: release) else { throw Failure.failed("TeX Live’s installer couldn’t be unpacked.", tail: []) }
            return Fetched(year: year, mirror: mirror, work: work)
        } catch {
            try? FileManager.default.removeItem(at: work)
            throw error
        }
    }

    /// Installs TeX Live into the layout's folder and returns the receipt. The folder must
    /// already belong to the user (see `Layout.prepareScript`).
    public func install(_ plan: TeXPlan, from fetched: Fetched, event: @escaping @Sendable (Event) -> Void) async throws -> Receipt {
        let fm = FileManager.default
        let (year, mirror, work, unpacked) = (fetched.year, fetched.mirror, fetched.work, fetched.unpacked)

        // A finished TeX goes to the Trash. One without a receipt is what an interrupted install left.
        let target = layout.texRoot(year)
        if fm.fileExists(atPath: target.path) {
            event(.step("Clearing the previous TeX"))
            if Receipt.read(layout)?.year == year { try layout.trashTeX(year: year) } else { try fm.removeItem(at: target) }
        }

        event(.step("Downloading packages"))
        let profile = work.appendingPathComponent("texquoin.profile")
        try Data(plan.profile(layout, year: year).utf8).write(to: profile)
        let log = work.appendingPathComponent("verified")
        let environment = environment(work: work, log: log)
        let location = mirror.isFileURL ? mirror.path : mirror.absoluteString
        try await runTeXLive("/usr/bin/perl", [unpacked.appendingPathComponent("install-tl").path, "-profile", profile.path, "-repository", location, "-no-interaction"],
                             environment: environment, directory: unpacked, log: log, what: "TeX Live’s installer stopped before it was finished. Try again, or see the log for the reason.", event: event)
        if !plan.additions.isEmpty {
            event(.step("Adding journal classes and tools"))
            // Checked afresh, so it needs a record of its own.
            let log = work.appendingPathComponent("verified-additions")
            try await tlmgr(["--repository", location, "install"] + plan.additions, year: year, environment: self.environment(work: work, log: log), log: log, event: event)
        }
        for program in ["pdflatex", "xelatex", "lualatex", "bibtex", "biber", "latexmk", "tlmgr"]
        where !fm.isExecutableFile(atPath: layout.bin(year).appendingPathComponent(program).path) {
            throw Failure.missingProgram(program)
        }
        let receipt = Receipt(year: year, plan: plan, installed: Date())
        try receipt.write(layout)
        return receipt
    }

    private func tlmgr(_ arguments: [String], year: Int, environment: [String: String], log: URL, event: @escaping @Sendable (Event) -> Void) async throws {
        try await runTeXLive(layout.bin(year).appendingPathComponent("tlmgr").path, arguments, environment: environment, directory: nil, log: log,
                             what: "TeX Live’s package manager stopped before it was finished. Try again, or see the log for the reason.", event: event)
    }

    /// Brings every package up to date.
    public func update(_ receipt: Receipt, event: @escaping @Sendable (Event) -> Void) async throws -> Receipt {
        let work = try makeWork()
        defer { try? FileManager.default.removeItem(at: work) }
        event(.step("Finding a fast CTAN mirror"))
        let mirror = try await fastestMirror { event(.log($0)) }
        event(.step("Updating packages"))
        let log = work.appendingPathComponent("verified")
        try await tlmgr(["--repository", mirror.isFileURL ? mirror.path : mirror.absoluteString, "update", "--self", "--all"], year: receipt.year,
                        environment: environment(work: work, log: log), log: log, event: event)
        var receipt = receipt
        receipt.updated = Date()
        try receipt.write(layout)
        return receipt
    }
}
