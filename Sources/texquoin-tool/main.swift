import Foundation
import TeXquoinCore

setvbuf(stdout, nil, _IOLBF, 0)

// A driver for trying the core without the app. Everything goes under --root, never the real system.
//   texquoin-tool install --root /tmp/try --size small [--repository URL-or-folder]
//   texquoin-tool update --root /tmp/try
//   texquoin-tool mirror --root /tmp/try      (which mirror it would use, and why not the others)
let arguments = Array(CommandLine.arguments.dropFirst())
if arguments.contains("--verify") || arguments.contains("--version") { exit(TeXLiveSignature.runAsGPG(arguments)) }

func option(_ name: String) -> String? {
    arguments.firstIndex(of: name).flatMap { $0 + 1 < arguments.count ? arguments[$0 + 1] : nil }
}
guard let command = arguments.first, let root = option("--root"), root != "/" else {
    print("usage: texquoin-tool install|update|mirror --root <folder> [--size small|everyday|full] [--repository <url>]")
    exit(2)
}
let layout = Layout(root: URL(fileURLWithPath: root))
let repository = option("--repository").map { $0.hasPrefix("http") ? URL(string: $0)! : URL(fileURLWithPath: $0) }
let installer = TeXInstaller(layout: layout, verifier: [URL(fileURLWithPath: CommandLine.arguments[0]).standardizedFileURL.path], repository: repository)
let started = Date()
@Sendable func stamp() -> String { String(format: "%6.1f", Date().timeIntervalSince(started)) }
func sh(_ script: String) async throws {
    let result = try await Command.run("/bin/sh", ["-c", script])
    if result.status != 0 { print(result.tail.joined(separator: "\n")); exit(1) }
}
let event: @Sendable (TeXInstaller.Event) -> Void = { event in
    switch event {
    case .step(let s): print(stamp(), "==", s)
    case .progress(let p): if p.index % 250 == 0 || p.index == p.total { print(stamp(), "\(p.index)/\(p.total) \(p.package)") }
    case .log(let l): if l.hasPrefix("Mirror") || l.contains("rror") { print(stamp(), l) }
    }
}
do {
    switch command {
    case "install":
        let plan = TeXPlan(size: option("--size").flatMap(TeXSize.init) ?? .small)
        let fetched = try await installer.fetchInstaller(for: plan, event: event)
        defer { fetched.discard() }
        try await sh(layout.prepareScript())
        let receipt = try await installer.install(plan, from: fetched, event: event)
        try await sh(layout.activateScript(year: receipt.year))
        print(stamp(), "installed", receipt.year, ExistingTeX.find(layout)?.root.path ?? "NOT FOUND")
    case "update":
        guard let receipt = Receipt.read(layout) else { print("nothing installed"); exit(1) }
        print(stamp(), "updated", try await installer.update(receipt, event: event).updated ?? "-")
    case "mirror":
        let mirror = try await installer.fastestMirror { print(stamp(), $0) }
        print(stamp(), mirror.absoluteString)
    default: exit(2)
    }
} catch {
    print(stamp(), "FAILED:", error.localizedDescription)
    if case TeXInstaller.Failure.failed(_, let tail) = error { print(tail.suffix(8).joined(separator: "\n")) }
    exit(1)
}
