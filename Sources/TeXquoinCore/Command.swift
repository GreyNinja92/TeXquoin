import Foundation
import Synchronization

/// Runs a program and hands back its output line by line.
public enum Command {
    public struct Result: Sendable { public var status: Int32; public var tail: [String] }

    public static func run(_ program: String, _ arguments: [String], environment: [String: String]? = nil, directory: URL? = nil,
                           line: @escaping @Sendable (String) -> Void = { _ in }) async throws -> Result {
        try Task.checkCancellation()
        let process = Process()
        // In a process group of its own, so that cancelling also stops the downloads it started.
        process.executableURL = URL(fileURLWithPath: "/usr/bin/perl")
        process.arguments = ["-e", "setpgrp(0,0); exec { $ARGV[0] } @ARGV or exit 127", program] + arguments
        if let environment { process.environment = environment }
        process.currentDirectoryURL = directory
        process.standardInput = FileHandle.nullDevice
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        let exited = DispatchSemaphore(value: 0)
        let status = Mutex<Int32>(-1)
        process.terminationHandler = { ended in
            status.withLock { $0 = ended.terminationReason == .exit ? ended.terminationStatus : 128 + ended.terminationStatus }
            exited.signal()
        }
        try process.run()
        try? pipe.fileHandleForWriting.close()
        let pid = process.processIdentifier
        let reader = pipe.fileHandleForReading
        let cancelled = Mutex(false)

        return try await withTaskCancellationHandler {
            let result: Result = await withCheckedContinuation { continuation in
                DispatchQueue.global(qos: .userInitiated).async {
                    var tail: [String] = []
                    var buffer = Data()
                    func emit(_ bytes: Data) {
                        let text = String(decoding: bytes, as: UTF8.self).trimmingCharacters(in: CharacterSet(charactersIn: "\r"))
                        tail.append(text)
                        if tail.count > 60 { tail.removeFirst(20) }
                        line(text)
                    }
                    while true {
                        let chunk = reader.availableData
                        if chunk.isEmpty { break }
                        buffer.append(chunk)
                        while let end = buffer.firstIndex(of: 10) {
                            emit(Data(buffer[buffer.startIndex..<end]))
                            buffer = Data(buffer[buffer.index(after: end)...])
                        }
                    }
                    if !buffer.isEmpty { emit(buffer) }
                    exited.wait()
                    continuation.resume(returning: Result(status: status.withLock { $0 }, tail: tail))
                }
            }
            if cancelled.withLock({ $0 }) { throw CancellationError() }
            return result
        } onCancel: {
            cancelled.withLock { $0 = true }
            kill(-pid, SIGTERM)
        }
    }
}
