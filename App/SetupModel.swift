import AppKit
import SwiftUI
import TeXsuiteCore

/// What the window shows and does.
@Observable
final class SetupModel {
    static let shared = SetupModel()

    enum TeXChoice: Hashable {
        case install(TeXSize)
        /// Use the TeX that's already here.
        case keep
    }

    enum Phase: Equatable {
        case choosing
        case working
        case finished
        case managing
        case failed(String)
    }

    struct Work: Equatable {
        var step = ""
        var fraction: Double = 0
        var package = ""
        var remaining: Duration?
        var isUpdate = false
    }

    var phase: Phase = .choosing
    var choice: TeXChoice = .install(.everyday)
    var chosenApps: Set<String> = []
    var work = Work()
    var log: [String] = []
    var showsLog = false

    private(set) var layout = Layout()
    private(set) var payload: Payload?
    private(set) var states: [String: Payload.State] = [:]
    private(set) var existing: ExistingTeX?
    private(set) var receipt: Receipt?
    private var task: Task<Void, Never>?
    private var downloaded = 0

    var isWorking: Bool { phase == .working }
    var apps: [PayloadApp] { payload?.apps ?? [] }
    /// The person's applications folder, or their own if they can't write to the shared one.
    var applications: URL {
        let shared = layout.applications
        if !layout.isSystem || FileManager.default.isWritableFile(atPath: shared.path) { return shared }
        return FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications")
    }

    init() {
        #if DEBUG
        // Try everything in an ordinary folder: TeXsuite --root /tmp/try
        if let i = CommandLine.arguments.firstIndex(of: "--root"), i + 1 < CommandLine.arguments.count {
            layout = Layout(root: URL(fileURLWithPath: CommandLine.arguments[i + 1]))
        }
        #endif
        payload = Bundle.main.resourceURL.flatMap { try? Payload(folder: $0.appendingPathComponent("Payload")) }
        refresh()
        chosenApps = Set(apps.filter { needsInstall($0) }.map(\.id))
        if let existing, !existing.isTeXsuite, let year = existing.year, year >= Calendar.current.component(.year, from: Date()) - 1 { choice = .keep }
        if receipt != nil { phase = .managing }
    }

    func refresh() {
        for app in apps { states[app.id] = payload?.state(of: app, in: applications) }
        existing = ExistingTeX.find(layout)
        receipt = Receipt.read(layout)
    }

    func state(_ app: PayloadApp) -> Payload.State { states[app.id] ?? .missing }
    func needsInstall(_ app: PayloadApp) -> Bool {
        switch state(app) { case .missing, .older: true; case .current, .other: false }
    }

    var canStart: Bool { choice != .keep || !chosenApps.isEmpty }

    /// Sizes and what macOS will ask, in one line under the button.
    var summary: String {
        guard case .install(let size) = choice else { return "Keeps your \(existing?.title ?? "TeX") and adds the apps." }
        func gigabytes(_ mb: Int) -> String { mb < 1000 ? "\(mb) MB" : "\((Double(mb) / 1000).formatted(.number.precision(.fractionLength(1)))) GB" }
        return "About \(gigabytes(size.downloadMB)) to download, \(gigabytes(size.installedMB)) on disk."
    }

    // MARK: Doing it

    private var installer: TeXInstaller { TeXInstaller(layout: layout, verifier: [Bundle.main.executablePath ?? CommandLine.arguments[0], "--gpg"]) }

    private func begin(_ work: Work, then body: @escaping () async throws -> Void) {
        guard !isWorking else { return }
        #if DEBUG
        // While the window is only being photographed, a click or a key press must not start anything.
        guard !isPosing else { return }
        #endif
        self.work = work
        log = []
        downloaded = 0
        phase = .working
        task = Task {
            let activity = ProcessInfo.processInfo.beginActivity(options: [.userInitiated, .idleSystemSleepDisabled], reason: "Setting up TeX")
            defer { ProcessInfo.processInfo.endActivity(activity) }
            do {
                try await body()
                refresh()
            } catch is CancellationError {
                refresh()
                phase = receipt == nil ? .choosing : .managing
            } catch {
                refresh()
                if case TeXInstaller.Failure.failed(_, let tail) = error, log.isEmpty { log = tail }
                phase = .failed(error.localizedDescription)
            }
        }
    }

    func start() {
        begin(Work(step: "Getting ready")) { [self] in
            let selected = apps.filter { chosenApps.contains($0.id) }
            if let open = selected.first(where: { app in isOpen(app) }) {
                throw Administrator.Failure.failed("\(open.name) is open. Quit it, then try again.")
            }
            if let payload {
                for app in selected {
                    work.step = "Installing \(app.name)"
                    try await payload.install(app, in: applications)
                }
            }
            if case .install(let size) = choice { try await installTeX(size) }
            work.fraction = 1
            phase = .finished
        }
    }

    private func isOpen(_ app: PayloadApp) -> Bool {
        layout.isSystem && needsInstall(app) && state(app) != .missing && !NSRunningApplication.runningApplications(withBundleIdentifier: app.bundleID).isEmpty
    }

    private func installTeX(_ size: TeXSize) async throws {
        let plan = TeXPlan(size: size, languages: size == .full ? [] : TeXPlan.languages(for: Locale.preferredLanguages),
                           usesLetterPaper: Locale.current.measurementSystem == .us)
        let installer = installer, layout = layout
        let events = watch(expectedKB: size.downloadMB * 1000)
        let fetched = try await installer.fetchInstaller(for: plan, event: events)
        defer { fetched.discard() }

        // With no other TeX to displace, everything macOS must allow is done at once, up front.
        // Otherwise the TeX in use stays the default until the new one is complete.
        let displaces = existing.map { !$0.isTeXsuite } ?? false
        work.step = "Waiting for your permission"
        try await Administrator.run(layout.prepareScript() + (displaces ? "" : layout.activateScript(year: fetched.year)),
                                    reason: "TeXsuite wants to make a folder for TeX in /usr/local.", layout: layout)
        let new = try await installer.install(plan, from: fetched, event: events)
        if displaces {
            work.step = "Waiting for your permission"
            work.package = ""
            work.remaining = nil
            NSApp.requestUserAttention(.informationalRequest)
            try await Administrator.run(layout.activateScript(year: new.year),
                                        reason: "TeXsuite wants to make TeX Live \(new.year) the default TeX on this Mac.", layout: layout)
        }
    }

    /// Turns the installer's events into what the window shows.
    private func watch(expectedKB: Int) -> @Sendable (TeXInstaller.Event) -> Void {
        { event in
            // In order, which separate tasks wouldn't promise.
            DispatchQueue.main.async { MainActor.assumeIsolated { [self] in
                switch event {
                case .step(let step):
                    work.step = step
                    work.package = ""
                    work.remaining = nil
                case .progress(let progress):
                    work.package = progress.package
                    downloaded += progress.kilobytes
                    if work.isUpdate {
                        work.fraction = Double(progress.index) / Double(max(progress.total, 1))
                    } else {
                        // The engines are prepared after the last package, hence not quite to the end.
                        work.fraction = max(work.fraction, min(Double(downloaded) / Double(expectedKB), 1) * 0.94)
                    }
                    if progress.index > 40 || work.isUpdate { work.remaining = progress.remaining }
                case .log(let line):
                    log.append(line)
                    if log.count > 6000 { log.removeFirst(1000) }
                }
            } }
        }
    }

    func update() {
        guard let receipt else { return }
        begin(Work(step: "Getting ready", isUpdate: true)) { [self] in
            _ = try await installer.update(receipt, event: watch(expectedKB: 1))
            phase = .managing
        }
    }

    func installApp(_ app: PayloadApp) {
        guard let payload else { return }
        begin(Work(step: "Installing \(app.name)")) { [self] in
            if isOpen(app) { throw Administrator.Failure.failed("\(app.name) is open. Quit it, then try again.") }
            try await payload.install(app, in: applications)
            phase = receipt == nil ? .choosing : .managing
        }
    }

    /// Takes TeX away again. The apps stay, and so does `texmf-local`.
    func removeTeX() {
        guard let receipt else { return }
        begin(Work(step: "Removing TeX")) { [self] in
            try await Administrator.run(layout.deactivateScript(year: receipt.year), reason: "TeXsuite wants to remove its TeX.", layout: layout)
            let layout = layout
            try await Task.detached { try layout.trashTeX(year: receipt.year) }.value
            choice = .install(.everyday)
            phase = .choosing
        }
    }

    func stop() async {
        task?.cancel()
        await task?.value
    }

    func open(_ app: PayloadApp) {
        NSWorkspace.shared.openApplication(at: applications.appendingPathComponent("\(app.name).app"), configuration: .init())
    }

    func leave() {
        refresh()
        phase = receipt == nil ? .choosing : .managing
    }

    #if DEBUG
    /// True while `Snapshots` is showing made-up states.
    var isPosing = false

    /// Sets up without a click, in a trial folder only: --root <folder> --unattended [--size small]
    func runUnattended() {
        guard !layout.isSystem else { return }
        if let i = CommandLine.arguments.firstIndex(of: "--size"), i + 1 < CommandLine.arguments.count, let size = TeXSize(rawValue: CommandLine.arguments[i + 1]) { choice = .install(size) }
        if CommandLine.arguments.contains("--keep") { choice = .keep }
        start()
        if let i = CommandLine.arguments.firstIndex(of: "--stop-after"), i + 1 < CommandLine.arguments.count, let seconds = Double(CommandLine.arguments[i + 1]) {
            Task {
                try? await Task.sleep(for: .seconds(seconds))
                await stop()
            }
        }
        Task {
            var last = ""
            while isWorking {
                let now = "\(work.step) \(Int(work.fraction * 100))% \(work.package)"
                if now != last { print(now); last = now }
                try? await Task.sleep(for: .seconds(2))
            }
            print("ended: \(phase); apps \(apps.map { "\($0.name) \(state($0))" }); TeX \(existing.map { "\($0.title) at \($0.root.path)" } ?? "none"); receipt \(receipt?.year ?? 0)")
            exit(phase == .finished ? 0 : 1)
        }
    }

    func pretend(existing: ExistingTeX?, receipt: Receipt?, states: [String: Payload.State]) {
        (self.existing, self.receipt, self.states) = (existing, receipt, states)
    }
    #endif
}
