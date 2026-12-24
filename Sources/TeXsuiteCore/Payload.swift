import CryptoKit
import Foundation
import Security

/// One of the apps that come with TeXsuite, as listed in `payload.json`.
public struct PayloadApp: Codable, Equatable, Sendable, Identifiable {
    public var name: String
    public var bundleID: String
    public var version: String
    public var archive: String
    public var sha256: String
    public var summary: String
    public var source: String
    public var licence: String
    public var id: String { bundleID }

    public init(name: String, bundleID: String, version: String, archive: String, sha256: String, summary: String, source: String, licence: String) {
        (self.name, self.bundleID, self.version, self.archive) = (name, bundleID, version, archive)
        (self.sha256, self.summary, self.source, self.licence) = (sha256, summary, source, licence)
    }
}

public struct Payload: Sendable {
    public var folder: URL
    public var apps: [PayloadApp]

    public init(folder: URL) throws {
        self.folder = folder
        apps = try JSONDecoder().decode([PayloadApp].self, from: Data(contentsOf: folder.appendingPathComponent("payload.json")))
    }

    public enum State: Equatable, Sendable { case missing, older(String), current(String), other }
    public enum Failure: Error, Equatable, LocalizedError {
        case damaged(String), otherApp(String), copy(String, String)
        public var errorDescription: String? {
            switch self {
            case .damaged(let n): "The copy of \(n) inside TeXsuite is damaged. Download TeXsuite again."
            case .otherApp(let n): "Applications already has a different app called \(n). Rename or move it, then try again."
            case .copy(let n, let why): "\(n) couldn’t be copied to Applications. \(why)"
            }
        }
    }

    public func state(of app: PayloadApp, in applications: URL) -> State {
        let bundle = applications.appendingPathComponent("\(app.name).app")
        guard FileManager.default.fileExists(atPath: bundle.path) else { return .missing }
        guard let info = NSDictionary(contentsOf: bundle.appendingPathComponent("Contents/Info.plist")),
              info["CFBundleIdentifier"] as? String == app.bundleID else { return .other }
        let version = info["CFBundleShortVersionString"] as? String ?? "0"
        return version.compare(app.version, options: .numeric) == .orderedAscending ? .older(version) : .current(version)
    }

    /// Unpacks an app, checks it, and puts it in Applications. A copy that is as new is left alone.
    public func install(_ app: PayloadApp, in applications: URL) async throws {
        switch state(of: app, in: applications) {
        case .current: return
        case .other: throw Failure.otherApp(app.name)
        case .missing, .older: break
        }
        let fm = FileManager.default
        let archive = folder.appendingPathComponent(app.archive)
        guard let data = try? Data(contentsOf: archive), SHA256.hash(data: data).map({ String(format: "%02x", $0) }).joined() == app.sha256 else {
            throw Failure.damaged(app.name)
        }
        do {
            try fm.createDirectory(at: applications, withIntermediateDirectories: true)
            // On the same volume as Applications, so the last step is a rename.
            let work = try fm.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: applications, create: true)
            defer { try? fm.removeItem(at: work) }
            let status = try await Command.run("/usr/bin/ditto", ["-x", "-k", archive.path, work.path]).status
            let unpacked = work.appendingPathComponent("\(app.name).app")
            guard status == 0, Self.isIntact(unpacked, bundleID: app.bundleID) else { throw Failure.damaged(app.name) }
            // The person has allowed TeXsuite, and this is the copy sealed inside it, so macOS
            // needn't ask about each app again.
            _ = try await Command.run("/usr/bin/xattr", ["-dr", "com.apple.quarantine", unpacked.path])
            let target = applications.appendingPathComponent("\(app.name).app")
            if fm.fileExists(atPath: target.path) {
                _ = try fm.replaceItemAt(target, withItemAt: unpacked)
            } else {
                try fm.moveItem(at: unpacked, to: target)
            }
        } catch let error as Failure {
            throw error
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw Failure.copy(app.name, error.localizedDescription)
        }
    }

    /// Whether the bundle's code signature is whole and it is the app it should be.
    static func isIntact(_ app: URL, bundleID: String) -> Bool {
        var code: SecStaticCode?
        guard SecStaticCodeCreateWithPath(app as CFURL, [], &code) == errSecSuccess, let code else { return false }
        let flags = SecCSFlags(rawValue: kSecCSCheckAllArchitectures | kSecCSCheckNestedCode | kSecCSStrictValidate)
        guard SecStaticCodeCheckValidity(code, flags, nil) == errSecSuccess else { return false }
        return NSDictionary(contentsOf: app.appendingPathComponent("Contents/Info.plist"))?["CFBundleIdentifier"] as? String == bundleID
    }
}
