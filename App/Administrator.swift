import Foundation
import TeXsuiteCore

/// Runs one of `Layout`'s short scripts as an administrator, through macOS's own password prompt.
enum Administrator {
    enum Failure: Error, LocalizedError {
        case declined
        case failed(String)
        var errorDescription: String? {
            switch self {
            case .declined: "TeXsuite needs an administrator’s permission to set up TeX. Nothing was changed."
            case .failed(let why): "macOS’s TeX folder couldn’t be set up. \(why)"
            }
        }
    }

    static func run(_ script: String, reason: String, layout: Layout) async throws {
        // A trial in an ordinary folder needs no permission.
        let result = layout.isSystem
            ? try await Command.run("/usr/bin/osascript", [
                "-e", "on run argv", "-e", "do shell script (item 1 of argv) with prompt (item 2 of argv) with administrator privileges", "-e", "end run",
                script, reason])
            : try await Command.run("/bin/sh", ["-c", script])
        guard result.status == 0 else {
            let output = result.tail.joined(separator: " ")
            throw output.contains("(-128)") ? Failure.declined : Failure.failed(output)
        }
    }
}
